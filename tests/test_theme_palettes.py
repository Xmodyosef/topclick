"""Every Naqra theme is a full, distinct, readable palette.

Non-legacy themes carry explicit hex palettes in SharedThemeCatalog;
legacy m1..m20/e1..e3 keep historical key RGB with derived presentation.
"""
import math
import re
from pathlib import Path

CATALOG = Path(__file__).resolve().parents[1] / "personalkeyboard-source/Shared/Models/SharedThemeCatalog.swift"

SPEC = re.compile(
    r'\.init\(id: "(?P<id>[^"]+)", title: "[^"]*", red: (?P<r>[0-9.]+), green: (?P<g>[0-9.]+), '
    r'blue: (?P<b>[0-9.]+), dark: (?P<dark>true|false), legacy: (?P<legacy>true|false)'
    r'(?:, bg: "(?P<bg>[0-9A-F]{6})", bgEnd: "(?P<bgEnd>[0-9A-F]{6})", keyTop: "(?P<top>[0-9A-F]{6})", '
    r'text: "(?P<text>[0-9A-F]{6})", accent: "(?P<accent>[0-9A-F]{6})", border: "(?P<border>[0-9A-F]{6})")?\)'
)


def specs():
    out = {}
    for m in SPEC.finditer(CATALOG.read_text()):
        d = m.groupdict()
        d["dark"] = d["dark"] == "true"
        d["legacy"] = d["legacy"] == "true"
        d["key"] = tuple(round(float(d[k]) * 255) for k in "rgb")
        out[d["id"]] = d
    return out


def hx(v):
    return tuple(int(v[i:i + 2], 16) for i in (0, 2, 4))


def lum(c):
    def f(x):
        x /= 255
        return x / 12.92 if x <= 0.03928 else ((x + 0.055) / 1.055) ** 2.4
    r, g, b = (f(x) for x in c)
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast(a, b):
    la, lb = lum(a), lum(b)
    return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)


def legacy_text(spec):
    r, g, b = (float(spec[k]) for k in "rgb")
    if spec["dark"]:
        return (245, 245, 245)
    return tuple(round(max(0, v) * 255) for v in (r - 0.55, g - 0.55, b - 0.50))


def test_every_nonlegacy_theme_has_full_palette():
    for tid, s in specs().items():
        if s["legacy"] or tid in ("auto", "custom", "obsidian"):
            continue
        assert s["bg"] and s["top"] and s["text"] and s["accent"], tid


def test_text_contrast_readable_everywhere():
    for tid, s in specs().items():
        if tid in ("auto", "custom"):
            continue
        text = hx(s["text"]) if s["text"] else legacy_text(s)
        top = hx(s["top"]) if s["top"] else tuple(min(255, c + (26 if s["dark"] else 13)) for c in s["key"])
        assert min(contrast(text, s["key"]), contrast(text, top)) >= 4.5, (tid, contrast(text, s["key"]))


def test_no_two_themes_look_the_same():
    items = [(tid, s["key"]) for tid, s in specs().items() if tid not in ("auto", "custom")]
    for i, (a, ka) in enumerate(items):
        for b, kb in items[i + 1:]:
            assert math.dist(ka, kb) >= 6, (a, b, math.dist(ka, kb))


def test_accent_reads_on_key():
    for tid, s in specs().items():
        if not s["accent"]:
            continue
        assert contrast(hx(s["accent"]), s["key"]) >= 2.4, tid
