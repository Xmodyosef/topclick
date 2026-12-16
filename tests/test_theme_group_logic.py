"""Theme group fallback logic: Mark1..Mark7, newest writer wins.

Mirrors ThemeIO.resolvedThemeId() / ThemeStore delivery in Swift and
asserts both sides of the app/extension pair implement it. The device
signing itself cannot be tested here; this covers the logic that runs
once a container is granted.
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "personalkeyboard-source"

GROUPS = [f"group.Mark{i}" for i in range(1, 8)]


def resolve(candidates):
    """candidates: list of (group_index, id, epoch) in Mark1..Mark7 order.
    Newest epoch wins; ties keep the earliest group (Mark1 reference)."""
    best = None
    for cand in candidates:
        if best is None or cand[2] > best[2]:
            best = cand
    return best[1] if best else None


def test_owner_screenshot_scenario():
    # App stamped with Mark3 only, extension stamped with Mark3 only,
    # stale auto file frozen in Mark1-era container at epoch 0.
    # App writes obsidian@100 into every container it can reach (Mark3);
    # extension reads across its reachable containers (Mark3) -> obsidian.
    written = [(2, "obsidian", 100.0)]  # file + suite in group.Mark3
    assert resolve(written) == "obsidian"


def test_stale_file_never_outranks_fresh_choice():
    # Legacy plain-id file = epoch 0; fresh suite write wins.
    assert resolve([(0, "auto", 0.0), (0, "obsidian", 50.0)]) == "obsidian"


def test_newest_across_groups_wins():
    assert resolve([(0, "morning", 10.0), (4, "obsidian", 20.0)]) == "obsidian"
    assert resolve([(0, "obsidian", 30.0), (4, "morning", 20.0)]) == "obsidian"


def test_tie_keeps_mark1_reference():
    assert resolve([(0, "obsidian", 10.0), (2, "morning", 10.0)]) == "obsidian"


def test_no_container_no_theme():
    assert resolve([]) is None


def test_both_sides_try_all_groups_mark1_first():
    shared = (SRC / "Shared/Models/SharedKeyboardData.swift").read_text()
    assert '(1...7).map { "group.Mark\\($0)" }' in shared
    assert "accessibleAppGroups()" in shared
    assert "containerURL(forSecurityApplicationGroupIdentifier: group)" in shared

    app = (SRC / "App/Sources/Themes/ThemeModels.swift").read_text()
    assert "for group in accessibleGroups" in app  # writes every reachable group
    assert "deliveredGroups" in app  # delivery line names the group that worked

    ext = (SRC / "KeyboardExtension/Sources/Features/ThemeIO.swift").read_text()
    assert "for name in accessibleGroups" in ext  # reads/writes every reachable group
    assert "candidate.epoch > best!.epoch" in ext  # newest wins, ties keep earliest
    assert "themeKey { return resolvedThemeId() }" in ext  # theme never cached (#177)


def test_entitlements_carry_profile_granted_groups():
    # Owner's signed IPA: provision grants Mark1/4/5/6/7 but the signer
    # embedded NO application-groups, so no container existed at all.
    # Listing the granted groups in both entitlements files lets the
    # signer activate them in app and extension alike.
    for rel in ("App/Config/PersonalKeyboard.entitlements",
                "KeyboardExtension/Config/KeyboardExtension.entitlements"):
        text = (SRC / rel).read_text()
        for i in (1, 4, 5, 6, 7):
            assert f"<string>group.Mark{i}</string>" in text, rel
