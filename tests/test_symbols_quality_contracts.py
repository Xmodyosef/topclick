"""Symbols-page quality contracts (owner note 2026-12-16).

«خانة الرموز ليست بنفس جودة اللوحه» — the symbols page must match the
letters page: grouped pages, no duplicated glyphs, period only on the
bottom key, «﷼» on a wide last-row key, and per-category optical sizing
(point size + baseline) instead of one flat 24pt for every symbol.
"""
from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "personalkeyboard-source"

# Every glyph reachable before 0.2.15 stays reachable, except "." and "·"
# (the period lives on the always-visible bottom key; "•" covers the dot).
ESSENTIAL_AR = set("؟!،؛:\"'«»…-+=٪*/&@#`()﷼$€£[]{}<>\\|~^•°×÷∞≈≠±µ¥§¶†‡‰◊©®™✓✗★_")
ESSENTIAL_EN = set("?!,;:\"'«»…-+=%*/&@#`()$€£¥[]{}<>\\|~^•°×÷∞≈≠±µ§¶†‡‰◊©®™✓✗★_")


def _pages() -> dict[str, list]:
    layouts = json.loads(
        (SOURCE / "KeyboardExtension/Resources/keyboard_layouts.json").read_text(encoding="utf-8")
    )
    return {
        "arabic": layouts["arabic_symbol_pages"],
        "english": layouts["english_symbol_pages"],
    }


def _flat(pages: list) -> list[str]:
    return [key for page in pages for row in page for key in row]


def test_no_duplicate_glyphs_across_symbol_pages() -> None:
    for lang, pages in _pages().items():
        flat = _flat(pages)
        assert len(flat) == len(set(flat)), f"{lang}: duplicated glyphs in symbol pages"
        assert flat.count("#") == 1 and flat.count("_") == 1


def test_period_only_on_bottom_key() -> None:
    for lang, pages in _pages().items():
        assert "." not in _flat(pages), f"{lang}: period duplicated in the grid"


def test_essential_symbols_still_reachable() -> None:
    pages = _pages()
    assert ESSENTIAL_AR <= set(_flat(pages["arabic"]))
    assert ESSENTIAL_EN <= set(_flat(pages["english"]))


def test_riyal_on_wide_last_row() -> None:
    arabic = _pages()["arabic"]
    assert "﷼" in arabic[0][3], "﷼ must sit on the wide last row of page 1"
    assert len(arabic[0][3]) < len(arabic[0][0])


def test_catalog_mirrors_json() -> None:
    catalog = (SOURCE / "Shared/Models/KeyboardSymbolCatalog.swift").read_text(encoding="utf-8")
    for lang, pages in _pages().items():
        for key in _flat(pages):
            if key in ('"', "\\"):
                continue
            assert f'"{key}"' in catalog, f"{lang}: {key!r} in JSON but not in catalog"


def test_optical_sizing_categories() -> None:
    metrics = (SOURCE / "Shared/Models/KeyboardGlyphMetrics.swift").read_text(encoding="utf-8")
    assert "pointSize(for" in metrics and "baselineOffset(for" in metrics
    assert "symbolPointSize: CGFloat = 24" not in metrics, "flat 24pt symbol size is the bug"
    hold = (SOURCE / "KeyboardExtension/Sources/Input/KeyboardViewController+Hold.swift").read_text(encoding="utf-8")
    assert "baselineOffset" in hold and "minimumScaleFactor = 0.8" in hold
    paint = (SOURCE / "KeyboardExtension/Sources/UI/KeyboardViewController+Paint.swift").read_text(encoding="utf-8")
    assert "attributedTitle" in paint, "paint must re-ink attributed titles on theme change"
    bottom = (SOURCE / "KeyboardExtension/Sources/UI/KeyboardViewController+Bottom.swift").read_text(encoding="utf-8")
    assert 'pointSize(for: ".")' in bottom, "bottom period uses the same optical sizing"
