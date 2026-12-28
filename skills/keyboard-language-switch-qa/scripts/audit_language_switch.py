#!/usr/bin/env python3
"""Audit source contracts for multilingual custom-keyboard transitions."""
from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path


def function_body(source: str, signature: str) -> str:
    """Return a Swift method body using the repository's four-space method layout."""
    match = re.search(r"(?m)^    (?:(?:@objc|override) )*func " + re.escape(signature) + r"[^\n]*\{", source)
    if not match:
        return ""
    start = match.end()
    end = re.search(r"(?m)^    \}", source[start:])
    return source[start:start + end.start()] if end else ""


def audit(source_root: Path) -> dict:
    input_path = source_root / "KeyboardExtension/Sources/Input/KeyboardViewController+Input.swift"
    controller_path = source_root / "KeyboardExtension/Sources/Lifecycle/KeyboardViewController.swift"
    if not input_path.is_file() or not controller_path.is_file():
        raise FileNotFoundError("expected KeyboardViewController input and lifecycle sources")
    input_source = input_path.read_text(encoding="utf-8")
    controller = controller_path.read_text(encoding="utf-8")

    findings: list[dict[str, str]] = []

    def check(code: str, severity: str, condition: bool, message: str) -> None:
        if not condition:
            findings.append({"code": code, "severity": severity, "message": message})

    toggle = function_body(input_source, "toggleLanguage")
    space_drag = function_body(input_source, "spaceDrag")
    space_tap = function_body(input_source, "spaceTouchUp()")
    scheduler = function_body(input_source, "scheduleLanguageRebuild()")
    suggestions = function_body(input_source, "suggestions()")
    has_suggestions_fn = bool(suggestions) or "func suggestions()" in input_source
    has_lazy_text_checker = re.search(r"(?m)^\s*lazy var textChecker\s*=\s*UITextChecker\(\)", controller) is not None
    has_any_text_checker = "UITextChecker" in input_source or "UITextChecker" in controller

    check(
        "LANG001",
        "high",
        bool(toggle) and re.search(r"primaryLanguage\s*=", toggle) is None,
        "primaryLanguage stays frozen at the ar identity: announcing en inside "
        "the ar-RTL extension is the prime suspect for the measured +25 MiB "
        "English-state jump under Full Access (0.2.27).",
    )
    check(
        "LANG002", "high",
        bool(space_drag) and "toggleLanguage(" in space_drag and "isLanguageSwipe" in space_drag,
        "The space-bar swipe must use the shared transition helper.",
    )
    check(
        "LANG003", "high",
        bool(space_tap) and "toggleLanguage(" not in space_tap,
        "Double-space must stay two ordinary spaces, never a language switch.",
    )
    check(
        "LANG004", "medium",
        bool(toggle) and "scheduleLanguageRebuild()" in toggle and "rebuild()" not in toggle,
        "Language transitions should schedule a coalesced rebuild rather than rebuilding inline.",
    )
    check(
        "LANG005", "medium",
        bool(scheduler)
        and "languageRebuildScheduled" in scheduler
        and "DispatchQueue.main.async" in scheduler
        and "applyLanguageSurface()" in scheduler
        and "remountLetterMiddleForLanguage()" in scheduler
        and "rebuild()" not in scheduler,
        "Language scheduler must coalesce on main, run surface then remount, "
        "and must never call full rebuild() (measured +~26 MiB under Full Access).",
    )
    if has_suggestions_fn:
        # Legacy path: suggestions present must reuse one controller-owned checker.
        check(
            "LANG006", "high",
            bool(suggestions) and "textChecker" in suggestions and "UITextChecker()" not in suggestions,
            "Suggestion generation must reuse the controller's UITextChecker instead of allocating it per call.",
        )
        check(
            "LANG007", "medium",
            has_lazy_text_checker,
            "The keyboard controller should lazily retain one UITextChecker instance.",
        )
    else:
        # Removed-by-design path (no suggestions strip): no checker at all.
        check(
            "LANG006", "high",
            not has_any_text_checker,
            "When suggestions are absent, UITextChecker must also be absent.",
        )
        check(
            "LANG007", "medium",
            not has_lazy_text_checker and "textChecker" not in controller and "textChecker" not in input_source,
            "When suggestions are absent, the controller must not retain textChecker.",
        )

    # Catch independent language mutations outside the shared transition helper.
    direct_mutations = [
        f"{path.name}:{number}"
        for path in sorted((source_root / "KeyboardExtension/Sources").rglob("*.swift"))
        for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1)
        if re.search(r"\blanguage\s*=\s*language\s*==", line)
        and path != input_path
    ]
    check(
        "LANG008", "medium",
        not direct_mutations,
        "Language state is mutated outside the shared input transition helper: " + ", ".join(direct_mutations),
    )
    check(
        "LANG009", "medium",
        bool(space_tap) and "deleteBackward" not in space_tap,
        "Space tap must never delete text (double-space period/switch removed).",
    )

    return {
        "source_root": str(source_root),
        "status": "findings" if findings else "pass",
        "finding_count": len(findings),
        "findings": findings,
        "interpretation": "Static source contracts only; no UIKit runtime or physical-device behavior is proven.",
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="personalkeyboard-source directory")
    parser.add_argument("--json", action="store_true", help="emit machine-readable JSON")
    parser.add_argument("--strict", action="store_true", help="exit 1 when any finding exists")
    args = parser.parse_args()
    try:
        report = audit(args.source.resolve())
    except (OSError, FileNotFoundError) as error:
        print(f"ERROR: {error}", file=sys.stderr)
        return 2
    if args.json:
        print(json.dumps(report, ensure_ascii=False, indent=2))
    else:
        print(f"Language-switch source audit: {report['status']} ({report['finding_count']} findings)")
        for item in report["findings"]:
            print(f"{item['severity'].upper()} {item['code']}: {item['message']}")
        print(report["interpretation"])
    return 1 if args.strict and report["findings"] else 0


if __name__ == "__main__":
    raise SystemExit(main())
