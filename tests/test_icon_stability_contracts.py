"""Icon stability: kept chrome glyphs must survive page/theme swaps."""
from pathlib import Path
SRC = Path(__file__).resolve().parents[1] / "personalkeyboard-source"
def read(rel): return (SRC / rel).read_text(encoding="utf-8")

def test_enter_icon_is_return_not_download():
    bottom = read("KeyboardExtension/Sources/UI/KeyboardViewController+Bottom.swift")
    assert 'iconKey("return"' in bottom
    assert "arrow.down.to.line" not in bottom

def test_space_key_is_labelled():
    bottom = read("KeyboardExtension/Sources/UI/KeyboardViewController+Bottom.swift")
    assert 'control("مسافة"' in bottom

def test_icons_self_heal_on_rebuild_swap_and_appear():
    paint = read("KeyboardExtension/Sources/UI/KeyboardViewController+Paint.swift")
    assert "naqraSymbol" in paint and ".alwaysTemplate" in paint
    assert "func refreshChromeIcons" in paint
    assert "bringSubviewToFront(imageView)" in paint
    build = read("KeyboardExtension/Sources/UI/KeyboardViewController+BuildUI.swift")
    assert build.count("refreshChromeIcons(in: view)") >= 2
    life = read("KeyboardExtension/Sources/Lifecycle/KeyboardViewController.swift")
    assert "refreshChromeIcons(in: view)" in life
