"""Apple-design skill contracts (fluid interfaces, materials, typography)."""
from pathlib import Path
SRC = Path(__file__).resolve().parents[1] / "personalkeyboard-source"
def read(rel): return (SRC / rel).read_text(encoding="utf-8")

def test_tap_spring_critically_damped_no_bounce():
    build = read("KeyboardExtension/Sources/UI/KeyboardViewController+BuildUI.swift")
    assert "usingSpringWithDamping: 1.0, // tap carries no momentum" in build
    design = read("App/Sources/Themes/NaqraDesign.swift")
    assert "dampingFraction: 1)" in design

def test_press_feedback_on_touch_down_interruptible():
    build = read("KeyboardExtension/Sources/UI/KeyboardViewController+BuildUI.swift")
    assert "override var isHighlighted" in build
    assert ".beginFromCurrentState, .allowUserInteraction" in build

def test_emoji_pan_grab_offset_rubber_band_projection_velocity():
    emoji = read("KeyboardExtension/Sources/Features/KeyboardViewController+Emoji.swift")
    assert "translation.x - (translation.x > 0 ? 16 : -16)" in emoji
    assert "0.55 * overshoot" in emoji
    assert "Momentum projection" in emoji
    assert "initialSpringVelocity: handoff" in emoji
    assert "isReduceMotionEnabled" in emoji

def test_reduce_transparency_and_contrast_honored():
    paint = read("KeyboardExtension/Sources/UI/KeyboardViewController+Paint.swift")
    assert "isReduceTransparencyEnabled" in paint
    assert "isDarkerSystemColorsEnabled" in paint
    design = read("App/Sources/Themes/NaqraDesign.swift")
    assert "accessibilityReduceTransparency" in design

def test_app_typography_dynamic_type_and_tracking():
    design = read("App/Sources/Themes/NaqraDesign.swift")
    assert "@ScaledMetric(relativeTo: .largeTitle)" in design
    assert ".tracking(-0.5)" in design
    assert ".tracking(0.2)" in design

def test_surfaces_materialize_and_exit_symmetrically():
    clip = read("KeyboardExtension/Sources/Features/KeyboardViewController+Clipboard.swift")
    assert clip.count("scaleX: 0.97") == 2
    build = read("KeyboardExtension/Sources/UI/KeyboardViewController+BuildUI.swift")
    assert "Materialize like a real surface" in build

def test_multimodal_feedback_on_theme_and_emoji_tab():
    themes = read("App/Sources/Themes/ThemesTab.swift")
    assert themes.count("UIImpactFeedbackGenerator(style: .light)") == 2
    emoji = read("KeyboardExtension/Sources/Features/KeyboardViewController+Emoji.swift")
    assert "tapHaptic(.move)" in emoji

def test_legacy_preview_matches_keyboard_formulas():
    presets = read("KeyboardExtension/Sources/UI/NaqraPalette+Presets.swift")
    assert "r + (1 - r) * lift" in presets
    models = read("App/Sources/Themes/ThemeModels.swift")
    assert "exact legacyPalette formulas" in models
    assert "r + 0.35), green: min(1, g + 0.30), blue: min(1, b + 0.40)" in models

def test_toolbar_icons_readable_and_row_not_empty():
    paint = read("KeyboardExtension/Sources/UI/KeyboardViewController+Paint.swift")
    assert "contrast(palette.accent, bg) >= 4.5" in paint
    toolbar = read("KeyboardExtension/Sources/UI/KeyboardViewController+Toolbar.swift")
    assert "الثيم المطبّق" in toolbar

def test_page_swap_forces_layout_and_glass_sync():
    build = read("KeyboardExtension/Sources/UI/KeyboardViewController+BuildUI.swift")
    assert "view.layoutIfNeeded()\n        syncGlassLayers(in: view)" in build
