#!/usr/bin/env python3
"""Build a lightweight subset fallback font (BencaoRareFallback.ttf) from
PlangothicP1-Regular.ttf (SIL OFL 1.1) covering all rare / non-GB2312 CJK characters
used in bencao_data.json.
"""

from __future__ import annotations

import json
from pathlib import Path
from fontTools.ttLib import TTFont
from fontTools.subset import Subsetter, Options


ROOT = Path(__file__).resolve().parents[1]
JSON_PATH = ROOT / "assets" / "data" / "bencao_data.json"
OUT_FONT = ROOT / "assets" / "fonts" / "BencaoRareFallback.ttf"
OUT_LICENSE = ROOT / "assets" / "fonts" / "OFL-LICENSE.txt"

SOURCE_FONT_CANDIDATES = [
    Path(r"C:\Users\Procoo\.gemini\antigravity\brain\c8136b9a-341f-44ca-9bbf-69c1eecba27e\scratch\fonts\LXGWWenKai-Regular.ttf"),
    ROOT / "scripts" / "LXGWWenKai-Regular.ttf",
]

EXTRA_RARE_CHARS = (
    "皯䗪蟅瞤奭喎暍痎尪鲗鰂齼憹慓澼齄薢瓫聤瘲皻盦鬾衃蠷硇葍䵟蚘蚥蚳蛩蛪蜷蝍"
    "慊憭瘈疭瘛痀痁痟痾瘑瘜礔箄緛胇胻膍膹蒻薎藘傎抆捽搰晛枓枲栅桲榜橚沅沇浥涟濈煻燖"
    "仔伧佺厔呰呴呵嗢垽墐姤尰庢彷悗捽"
)


def is_cjk_char(cp: int) -> bool:
    return (
        (0x3400 <= cp <= 0x4DBF)
        or (0x4E00 <= cp <= 0x9FFF)
        or (0xF900 <= cp <= 0xFAFF)
        or (0x20000 <= cp <= 0x3FFFF)
    )


def collect_rare_chars() -> set[str]:
    data_text = JSON_PATH.read_text(encoding="utf-8")
    rare: set[str] = set()
    for ch in data_text + EXTRA_RARE_CHARS:
        cp = ord(ch)
        if not is_cjk_char(cp):
            continue
        # Any CJK char outside GB2312 (commonly missing in basic/older mobile CJK fonts)
        try:
            ch.encode("gb2312")
        except UnicodeEncodeError:
            rare.add(ch)
        # Also include CJK Extension A and compatibility/unusual blocks unconditionally
        if not (0x4E00 <= cp <= 0x9FFF):
            rare.add(ch)
    return rare


def find_source_font() -> Path:
    for cand in SOURCE_FONT_CANDIDATES:
        if cand.exists():
            return cand
    raise FileNotFoundError(
        "PlangothicP1-Regular.ttf not found. Download from Plangothic_Project releases."
    )


def main() -> None:
    rare_chars = collect_rare_chars()
    print(f"Collected rare/non-GB2312 CJK chars: {len(rare_chars)}")

    src_font_path = find_source_font()
    font = TTFont(src_font_path)
    cmap = font.getBestCmap() or {}

    missing = [ch for ch in sorted(rare_chars) if ord(ch) not in cmap]
    print(f"Missing in source font ({src_font_path.name}): {len(missing)} {missing}")
    if missing:
        raise RuntimeError(f"Source font missing glyphs: {missing}")

    OUT_FONT.parent.mkdir(parents=True, exist_ok=True)
    options = Options()
    options.layout_features = ["*"]
    options.hinting = True
    options.glyph_names = False
    subsetter = Subsetter(options=options)
    subsetter.populate(text="".join(sorted(rare_chars)))
    subsetter.subset(font)
    font.save(OUT_FONT)

    # Verify generated subset font
    sub_font = TTFont(OUT_FONT)
    sub_cmap = sub_font.getBestCmap() or {}
    sub_missing = [ch for ch in sorted(rare_chars) if ord(ch) not in sub_cmap]
    assert not sub_missing, f"Subset font missing glyphs: {sub_missing}"

    size_kb = OUT_FONT.stat().st_size / 1024.0
    print(f"Generated {OUT_FONT} ({size_kb:.1f} KB), 100% coverage of {len(rare_chars)} rare chars.")

    OUT_LICENSE.write_text(
        "BencaoRareFallback.ttf is a character-subset build derived from LXGWWenKai-Regular.ttf\n"
        "(https://github.com/lxgw/LxgwWenKai),\n"
        "licensed under the SIL Open Font License, Version 1.1 (OFL-1.1).\n"
        "Copyright (c) LXGW WenKai Authors.\n",
        encoding="utf-8",
    )


if __name__ == "__main__":
    main()
