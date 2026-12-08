#!/usr/bin/env python3
"""
Compose Neo-Chinese app icon by removing central botanical art inside the cinnabar frame,
extracting the calligraphic '藥' character from 藥.jpg, tinting it deep ink-green (#224A40-#2E5E52),
and producing both a 1024x1024 master PNG and a multi-launcher preview sheet.
"""

from collections import deque
import math
import os
from PIL import Image, ImageDraw, ImageFont, ImageOps

BASE_ICON_PATH = "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/33da4af5-a07b-4310-92fa-12056be68307/bencao_app_icon_1796526369609.jpg"
CALLIGRAPHY_PATH = "/home/antigravity/藥.jpg"
ARTIFACT_DIR = "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/33da4af5-a07b-4310-92fa-12056be68307"
OUT_MASTER = os.path.join(ARTIFACT_DIR, "bencao_icon_yao_v2.png")
OUT_BACKUP = "/home/antigravity/bencao_app/scripts/bencao_icon_yao_v2.png"
OUT_PREVIEW = os.path.join(ARTIFACT_DIR, "bencao_icon_yao_preview.png")


def build_seamless_paper_tile(base_img: Image.Image) -> Image.Image:
    """Create a seamless 1024x1024 paper texture matching inner-frame paper tone."""
    # Sample clean top paper strip (y: 16..206, x: 16..1008)
    strip = base_img.crop((16, 16, 1008, 206)).convert("RGB")
    sw, sh = strip.size

    # Measure average RGB inside clean top-left interior of the frame (around x=275..325, y=275..325)
    inner_sample = base_img.crop((275, 275, 325, 325)).convert("RGB")
    ipx = inner_sample.load()
    ir = ig = ib = 0
    cnt = 0
    for y in range(50):
        for x in range(50):
            r, g, b = ipx[x, y]
            if r > 220 and g > 215 and b > 200:
                ir += r
                ig += g
                ib += b
                cnt += 1
    target_avg = (ir / cnt, ig / cnt, ib / cnt) if cnt else (250.0, 246.0, 237.0)

    spx = strip.load()
    sr = sg = sb = 0
    scnt = sw * sh
    for y in range(sh):
        for x in range(sw):
            r, g, b = spx[x, y]
            sr += r
            sg += g
            sb += b
    strip_avg = (sr / scnt, sg / scnt, sb / scnt)

    dr = target_avg[0] - strip_avg[0]
    dg = target_avg[1] - strip_avg[1]
    db = target_avg[2] - strip_avg[2]

    # Mirror-tile vertically and horizontally for seamless continuity
    m_v = ImageOps.flip(strip)
    tile_2h = Image.new("RGB", (sw, sh * 2))
    tile_2h.paste(strip, (0, 0))
    tile_2h.paste(m_v, (0, sh))

    tile_2x2 = Image.new("RGB", (sw * 2, sh * 2))
    tile_2x2.paste(tile_2h, (0, 0))
    tile_2x2.paste(ImageOps.mirror(tile_2h), (sw, 0))

    canvas = Image.new("RGB", (1024, 1024))
    tw, th = tile_2x2.size
    for y0 in range(0, 1024, th):
        for x0 in range(0, 1024, tw):
            canvas.paste(tile_2x2, (x0, y0))

    cpx = canvas.load()
    for y in range(1024):
        for x in range(1024):
            r, g, b = cpx[x, y]
            cpx[x, y] = (
                max(0, min(255, int(round(r + dr)))),
                max(0, min(255, int(round(g + dg)))),
                max(0, min(255, int(round(b + db)))),
            )
    return canvas


def clean_frame_interior(base_img: Image.Image) -> Image.Image:
    """Erase the green botanical herb inside the red seal frame while preserving the seal border."""
    base = base_img.convert("RGB")
    paper = build_seamless_paper_tile(base)
    w, h = base.size
    bpx = base.load()
    ppx = paper.load()

    # Identify exact cinnabar red border pixels vs interior
    is_red = [[False] * w for _ in range(h)]
    for y in range(220, 804):
        for x in range(220, 804):
            r, g, b = bpx[x, y]
            # Red seal border or its warm anti-aliased edge
            if r > 140 and (r - g) > 30 and (r - b) > 38:
                is_red[y][x] = True

    # Find interior bounds per row/col by scanning inward from outer seal frame (234..789)
    out = base.copy()
    opx = out.load()

    for y in range(258, 766):
        # Find left inner red boundary and right inner red boundary on this row
        reds_left = [x for x in range(225, 310) if is_red[y][x]]
        reds_right = [x for x in range(715, 800) if is_red[y][x]]
        if not reds_left or not reds_right:
            continue
        x_start = max(reds_left) + 1
        x_end = min(reds_right) - 1
        if x_start >= x_end:
            continue
        for x in range(x_start, x_end + 1):
            r, g, b = bpx[x, y]
            # Skip any stray red fleck touching the border
            if is_red[y][x]:
                continue
            # Check distance to nearest red pixel in small 4px window for gentle edge blend
            min_d = 99.0
            for dy in range(-4, 5):
                yy = y + dy
                if 0 <= yy < h:
                    for dx in range(-4, 5):
                        xx = x + dx
                        if 0 <= xx < w and is_red[yy][xx]:
                            d = math.hypot(dx, dy)
                            if d < min_d:
                                min_d = d
            if min_d <= 2.2:
                # Preserve natural anti-aliased seal inner edge transition
                continue
            elif min_d <= 4.0:
                t = (min_d - 2.2) / 1.8
                pr, pg, pb = ppx[x, y]
                opx[x, y] = (
                    int(r * (1 - t) + pr * t),
                    int(g * (1 - t) + pg * t),
                    int(b * (1 - t) + pb * t),
                )
            else:
                opx[x, y] = ppx[x, y]

    # Also ensure corners inside rounded inner boundary (top/bottom rows 258..275 and 748..766) are spotless
    return out


def extract_calligraphy_yao(path: str) -> Image.Image:
    """
    Extract white-on-dark-stone calligraphic '藥' from 藥.jpg, filter isolated stone speckles,
    and tint with deep ink-green (#224A40 core -> #2E5E52 stroke edge).
    Returns a tightly cropped RGBA glyph image.
    """
    src = Image.open(path).convert("RGB")
    w, h = src.size
    px = src.load()

    # Compute enhanced luminance + slight warmness score (ink strokes are warm cream ~160-207, stone is cool gray ~64-95)
    alpha_grid = [[0] * w for _ in range(h)]
    low_t = 122.0
    high_t = 182.0

    for y in range(h):
        for x in range(w):
            # Clear outermost 6px border margin to avoid rubbing edge noise
            if x < 6 or x >= w - 6 or y < 6 or y >= h - 6:
                continue
            r, g, b = px[x, y]
            lum = 0.299 * r + 0.587 * g + 0.114 * b
            # Slight boost if warm off-white stone rubbing vs neutral dark slate
            warm_bonus = max(0.0, (r - b) * 0.45)
            score = lum + warm_bonus
            if score <= low_t:
                a = 0
            elif score >= high_t:
                a = 255
            else:
                norm = (score - low_t) / (high_t - low_t)
                a = int(round((norm ** 0.90) * 255))
            alpha_grid[y][x] = a

    # Connected component filtering on alpha >= 32
    visited = [[False] * w for _ in range(h)]
    components = []
    for y in range(h):
        for x in range(w):
            if alpha_grid[y][x] >= 32 and not visited[y][x]:
                q = deque([(x, y)])
                visited[y][x] = True
                pts = []
                max_a = 0
                while q:
                    cx, cy = q.popleft()
                    pts.append((cx, cy))
                    if alpha_grid[cy][cx] > max_a:
                        max_a = alpha_grid[cy][cx]
                    for dy in (-1, 0, 1):
                        ny = cy + dy
                        if 0 <= ny < h:
                            for dx in (-1, 0, 1):
                                nx = cx + dx
                                if 0 <= nx < w and not visited[ny][nx] and alpha_grid[ny][nx] >= 32:
                                    visited[ny][nx] = True
                                    q.append((nx, ny))
                components.append((len(pts), max_a, pts))

    components.sort(reverse=True, key=lambda c: c[0])
    print("Calligraphy connected components (size, max_alpha):")
    for sz, ma, pts in components[:20]:
        xs = [p[0] for p in pts]
        ys = [p[1] for p in pts]
        print(f"  area={sz:5d}, max_a={ma:3d}, bbox=({min(xs)},{min(ys)})..({max(xs)},{max(ys)})")

    # Keep genuine character strokes and dots; drop tiny isolated stone flecks (< 40 px)
    keep_mask = [[False] * w for _ in range(h)]
    for sz, ma, pts in components:
        if sz >= 40:
            for cx, cy in pts:
                keep_mask[cy][cx] = True
        else:
            for cx, cy in pts:
                alpha_grid[cy][cx] = 0

    # Zero out weak disconnected fringe pixels adjacent to removed noise
    glyph = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    gpx = glyph.load()
    minx, maxx, miny, maxy = w, 0, h, 0

    for y in range(h):
        for x in range(w):
            a = alpha_grid[y][x]
            if a <= 8:
                continue
            # Ensure pixel belongs to or immediately borders a kept component
            near_kept = keep_mask[y][x]
            if not near_kept:
                for dy in (-2, -1, 0, 1, 2):
                    yy = y + dy
                    if 0 <= yy < h:
                        for dx in (-2, -1, 0, 1, 2):
                            xx = x + dx
                            if 0 <= xx < w and keep_mask[yy][xx]:
                                near_kept = True
                                break
                    if near_kept:
                        break
            if not near_kept:
                continue

            # Deep ink-green gradient by stroke density: core #224A40, feather edge #2E5E52
            t = a / 255.0
            cr = int(round(46 * (1 - t) + 34 * t))
            cg = int(round(94 * (1 - t) + 74 * t))
            cb = int(round(82 * (1 - t) + 64 * t))
            gpx[x, y] = (cr, cg, cb, a)

            if a >= 25:
                minx = min(minx, x)
                maxx = max(maxx, x)
                miny = min(miny, y)
                maxy = max(maxy, y)

    pad = 4
    crop_box = (
        max(0, minx - pad),
        max(0, miny - pad),
        min(w, maxx + pad + 1),
        min(h, maxy + pad + 1),
    )
    cropped = glyph.crop(crop_box)
    print("Cropped glyph size:", cropped.size, "from bbox:", crop_box)
    return cropped


def make_rounded_mask(size: int, radius: int) -> Image.Image:
    mask = Image.new("L", (size, size), 0)
    draw = ImageDraw.Draw(mask)
    draw.rounded_rectangle((0, 0, size - 1, size - 1), radius=radius, fill=255)
    return mask


def make_circle_mask(size: int) -> Image.Image:
    mask = Image.new("L", (size, size), 0)
    draw = ImageDraw.Draw(mask)
    draw.ellipse((0, 0, size - 1, size - 1), fill=255)
    return mask


def generate_preview_sheet(master: Image.Image, out_path: str):
    """Create a clean comparison preview showing large icon + Android launcher shapes on light & dark wallpapers."""
    W, H = 1280, 680
    sheet = Image.new("RGB", (W, H), (242, 238, 230))
    draw = ImageDraw.Draw(sheet)

    # Left panel: Large 1024 -> 500x500 crisp icon view
    large_size = 480
    large_icon = master.resize((large_size, large_size), Image.Resampling.LANCZOS)
    large_mask = make_rounded_mask(large_size, 84)
    # Shadow card behind large icon
    draw.rounded_rectangle((56, 76, 56 + large_size + 24, 76 + large_size + 24), radius=96, fill=(224, 218, 206))
    sheet.paste(large_icon, (68, 88), large_mask)

    # Right panel top: Light wallpaper simulation
    light_card = (620, 76, 1220, 326)
    draw.rounded_rectangle(light_card, radius=24, fill=(247, 248, 250), outline=(218, 214, 206), width=2)

    # Right panel bottom: Dark wallpaper simulation
    dark_card = (620, 356, 1220, 606)
    draw.rounded_rectangle(dark_card, radius=24, fill=(28, 30, 34))

    # For launcher preview, crop slightly (8%) like legacy/adaptive icon launcher framing
    cw, ch = master.size
    m = int(cw * 0.08)
    launcher_crop = master.crop((m, m, cw - m, ch - m))

    sizes_and_shapes = [
        ("144px", 144, "rounded", 675),
        ("144px", 144, "circle", 865),
        ("96px", 96, "rounded", 1060),
    ]

    for _, sz, shape, x_pos in sizes_and_shapes:
        icon_resized = launcher_crop.resize((sz, sz), Image.Resampling.LANCZOS)
        mask = make_circle_mask(sz) if shape == "circle" else make_rounded_mask(sz, int(sz * 0.22))
        y_light = 76 + (250 - sz) // 2
        y_dark = 356 + (250 - sz) // 2
        sheet.paste(icon_resized, (x_pos, y_light), mask)
        sheet.paste(icon_resized, (x_pos, y_dark), mask)

    # Small helper labels (English ASCII safe with default/DejaVu font so no missing CJK font tofu)
    try:
        font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 20)
        font_sm = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 16)
    except Exception:
        font = ImageFont.load_default()
        font_sm = font

    draw.text((74, 34), "Master Icon (1024x1024)", fill=(35, 31, 27), font=font)
    draw.text((624, 34), "Android Launcher Preview (Light & Dark)", fill=(35, 31, 27), font=font)
    draw.text((646, 94), "Light Wallpaper", fill=(94, 86, 77), font=font_sm)
    draw.text((646, 374), "Dark Wallpaper", fill=(185, 180, 172), font=font_sm)
    draw.text((692, 294), "Rounded 144", fill=(94, 86, 77), font=font_sm)
    draw.text((892, 294), "Circle 144", fill=(94, 86, 77), font=font_sm)
    draw.text((1065, 274), "App 96", fill=(94, 86, 77), font=font_sm)

    sheet.save(out_path, "PNG")


def main():
    base_img = Image.open(BASE_ICON_PATH)
    cleaned_base = clean_frame_interior(base_img)
    yao_glyph = extract_calligraphy_yao(CALLIGRAPHY_PATH)

    # Scale glyph to ~73% of the 500px inner clear box (365px max side)
    target_max = 365
    gw, gh = yao_glyph.size
    scale = target_max / max(gw, gh)
    nw = int(round(gw * scale))
    nh = int(round(gh * scale))
    yao_resized = yao_glyph.resize((nw, nh), Image.Resampling.LANCZOS)

    # Visual centering inside inner frame (x: 262..761 center ~511.5, y: 261..761 center ~511)
    paste_x = 512 - nw // 2
    paste_y = 512 - nh // 2 - 4  # slight optical upward lift

    master_rgba = cleaned_base.convert("RGBA")
    master_rgba.alpha_composite(yao_resized, dest=(paste_x, paste_y))
    master_rgb = master_rgba.convert("RGB")

    os.makedirs(ARTIFACT_DIR, exist_ok=True)
    master_rgb.save(OUT_MASTER, "PNG")
    master_rgb.save(OUT_BACKUP, "PNG")
    generate_preview_sheet(master_rgb, OUT_PREVIEW)
    print(f"Saved master: {OUT_MASTER}")
    print(f"Saved preview: {OUT_PREVIEW}")


if __name__ == "__main__":
    main()
