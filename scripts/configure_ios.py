#!/usr/bin/env python3
"""Configure generated iOS project metadata, Bundle ID, deployment target,
and AppIcon assets from scripts/bencao_icon_yao_v2.png.
"""

from __future__ import annotations

import json
import plistlib
import re
from pathlib import Path
from PIL import Image


ROOT = Path(__file__).resolve().parents[1]
IOS_DIR = ROOT / "ios"
INFO_PLIST = IOS_DIR / "Runner" / "Info.plist"
PBXPROJ = IOS_DIR / "Runner.xcodeproj" / "project.pbxproj"
APPICON_DIR = IOS_DIR / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
SRC_ICON = ROOT / "scripts" / "bencao_icon_yao_v2.png"

BUNDLE_ID = "com.bencao.yaoxinghuijie"
APP_DISPLAY_NAME = "本草药性汇解"
MIN_IOS_VERSION = "13.0"

# (idiom, size_pt, scale, filename, pixel_size)
ICON_SPECS: list[tuple[str, str, str, str, int]] = [
    ("iphone", "20x20", "2x", "Icon-App-20x20@2x.png", 40),
    ("iphone", "20x20", "3x", "Icon-App-20x20@3x.png", 60),
    ("iphone", "29x29", "1x", "Icon-App-29x29@1x.png", 29),
    ("iphone", "29x29", "2x", "Icon-App-29x29@2x.png", 58),
    ("iphone", "29x29", "3x", "Icon-App-29x29@3x.png", 87),
    ("iphone", "40x40", "2x", "Icon-App-40x40@2x.png", 80),
    ("iphone", "40x40", "3x", "Icon-App-40x40@3x.png", 120),
    ("iphone", "60x60", "2x", "Icon-App-60x60@2x.png", 120),
    ("iphone", "60x60", "3x", "Icon-App-60x60@3x.png", 180),
    ("ipad", "20x20", "1x", "Icon-App-20x20@1x.png", 20),
    ("ipad", "20x20", "2x", "Icon-App-20x20@2x.png", 40),
    ("ipad", "29x29", "1x", "Icon-App-29x29@1x.png", 29),
    ("ipad", "29x29", "2x", "Icon-App-29x29@2x.png", 58),
    ("ipad", "40x40", "1x", "Icon-App-40x40@1x.png", 40),
    ("ipad", "40x40", "2x", "Icon-App-40x40@2x.png", 80),
    ("ipad", "76x76", "1x", "Icon-App-76x76@1x.png", 76),
    ("ipad", "76x76", "2x", "Icon-App-76x76@2x.png", 152),
    ("ipad", "83.5x83.5", "2x", "Icon-App-83.5x83.5@2x.png", 167),
    ("ios-marketing", "1024x1024", "1x", "Icon-App-1024x1024@1x.png", 1024),
]


def update_info_plist(plist_path: Path = INFO_PLIST) -> None:
    with plist_path.open("rb") as f:
        plist = plistlib.load(f)
    plist["CFBundleDisplayName"] = APP_DISPLAY_NAME
    plist["CFBundleName"] = APP_DISPLAY_NAME
    plist["CFBundleDevelopmentRegion"] = "zh_CN"
    with plist_path.open("wb") as f:
        plistlib.dump(plist, f, sort_keys=False)
    print(f"Updated {plist_path}")


def update_pbxproj(pbx_path: Path = PBXPROJ) -> None:
    text = pbx_path.read_text(encoding="utf-8")

    # Preserve RunnerTests suffix while updating Runner bundle identifier
    def replace_bundle_id(m: re.Match[str]) -> str:
        val = m.group(1)
        if "RunnerTests" in val:
            return f"PRODUCT_BUNDLE_IDENTIFIER = {BUNDLE_ID}.RunnerTests;"
        return f"PRODUCT_BUNDLE_IDENTIFIER = {BUNDLE_ID};"

    text = re.sub(
        r"PRODUCT_BUNDLE_IDENTIFIER\s*=\s*([^;]+);",
        replace_bundle_id,
        text,
    )
    text = re.sub(
        r"IPHONEOS_DEPLOYMENT_TARGET\s*=\s*[^;]+;",
        f"IPHONEOS_DEPLOYMENT_TARGET = {MIN_IOS_VERSION};",
        text,
    )
    pbx_path.write_text(text, encoding="utf-8")
    print(f"Updated {pbx_path}")


def generate_app_icons(
    src_icon: Path = SRC_ICON,
    out_dir: Path = APPICON_DIR,
) -> None:
    if not src_icon.exists():
        raise FileNotFoundError(f"Source icon not found: {src_icon}")

    out_dir.mkdir(parents=True, exist_ok=True)
    img = Image.open(src_icon).convert("RGBA")
    # Flatten onto opaque rice-paper background (#F7F3EA) as iOS forbids alpha in AppIcon
    bg = Image.new("RGBA", img.size, (0xF7, 0xF3, 0xEA, 0xFF))
    composed = Image.alpha_composite(bg, img).convert("RGB")

    images_json = []
    written_files: set[str] = set()
    for idiom, size_pt, scale, filename, px in ICON_SPECS:
        if filename not in written_files:
            resized = composed.resize((px, px), Image.Resampling.LANCZOS)
            resized.save(out_dir / filename, format="PNG", optimize=True)
            written_files.add(filename)
        images_json.append(
            {
                "idiom": idiom,
                "size": size_pt,
                "scale": scale,
                "filename": filename,
            }
        )

    contents = {
        "images": images_json,
        "info": {"author": "xcode", "version": 1},
    }
    (out_dir / "Contents.json").write_text(
        json.dumps(contents, indent=2) + "\n",
        encoding="utf-8",
    )
    print(f"Generated {len(written_files)} iOS AppIcon files in {out_dir}")


def main() -> None:
    if not IOS_DIR.exists():
        raise RuntimeError(
            "ios/ directory missing. Run 'flutter create --platforms=ios --org com.bencao --project-name bencao_app .' first."
        )
    update_info_plist()
    update_pbxproj()
    generate_app_icons()


if __name__ == "__main__":
    main()
