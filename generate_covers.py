#!/usr/bin/env python3
"""
Generate album cover art for Scratch Club audio folders.

Usage:
    python3 generate_covers.py

Reads audio files from AUDIO_ROOT, writes cover.jpg into each album subfolder.
Season colour schemes:
    Season 1 — green / blue  (original logo colours)
    Season 2 — orange / red
    Season 3 — purple / pink
"""

import colorsys
import os
import re

from PIL import Image, ImageDraw, ImageFont

# ── Config ────────────────────────────────────────────────────────────────────
AUDIO_ROOT  = os.path.expanduser("~/Sites/music-app/scratch-club-audio-files")
LOGO_PATH   = os.path.expanduser("~/Downloads/ScratchClubLogo_rounded.png")
COVER_SIZE  = (1000, 1000)
OUTPUT_NAME = "cover.jpg"

# Hue shifts in degrees applied to each season (0 = no change)
HUE_SHIFTS = {1: 0, 2: -105, 3: 145}

# Album subfolder keywords (mirrors FolderNameParser.swift)
SKIP_KEYWORDS   = ["STEM", "DRUM KIT", "CUT SAMPLE", "SENTENCE"]
BEATS_KEYWORDS  = ["BEAT"]
MUSIC_KEYWORDS  = ["MUSIC", "SESSION"]

# ── Helpers ───────────────────────────────────────────────────────────────────

def parse_season(folder_name: str) -> int:
    upper = folder_name.upper()
    if "S3" in upper:
        return 3
    if "S2" in upper or "S-2" in upper:
        return 2
    return 1


def parse_volume(folder_name: str):
    upper = folder_name.upper()
    for pattern in [r"VOL(?:UME)?\.?\s*(\d+)", r"[-\s]V(\d+)(?:[-\s]|$)"]:
        m = re.search(pattern, upper)
        if m:
            return int(m.group(1))
    return None


def album_label(subfolder_name: str):
    upper = subfolder_name.upper()
    if any(k in upper for k in SKIP_KEYWORDS):
        return None
    if any(k in upper for k in BEATS_KEYWORDS):
        return "Beats"
    if any(k in upper for k in MUSIC_KEYWORDS):
        return "Music"
    return None


def shift_hue(image: Image.Image, degrees: float) -> Image.Image:
    """Shift the hue of every pixel by `degrees` (-180 to 180)."""
    if degrees == 0:
        return image
    img = image.convert("RGBA")
    pixels = img.load()
    shift = degrees / 360.0
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = pixels[x, y]
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            h = (h + shift) % 1.0
            r2, g2, b2 = colorsys.hsv_to_rgb(h, s, v)
            pixels[x, y] = (int(r2 * 255), int(g2 * 255), int(b2 * 255), a)
    return img


def best_font(size: int):
    candidates = [
        "/System/Library/Fonts/Supplemental/Impact.ttf",
        "/System/Library/Fonts/Helvetica.ttc",
        "/System/Library/Fonts/SFNSDisplay.ttf",
        "/System/Library/Fonts/SFNSText.ttf",
    ]
    for path in candidates:
        if os.path.exists(path):
            try:
                return ImageFont.truetype(path, size)
            except Exception:
                continue
    return ImageFont.load_default()


def make_cover(season: int, volume: int, label: str, hue_shift: float) -> Image.Image:
    # Background
    cover = Image.new("RGB", COVER_SIZE, (0, 0, 0))

    # Logo — hue-shifted, centred with padding
    logo_raw = Image.open(LOGO_PATH).convert("RGBA")
    logo = shift_hue(logo_raw, hue_shift)

    padding = 60
    max_logo = COVER_SIZE[0] - padding * 2
    logo.thumbnail((max_logo, max_logo), Image.LANCZOS)

    lx = (COVER_SIZE[0] - logo.width) // 2
    ly = (COVER_SIZE[1] - logo.height) // 2 - 40  # shift up slightly to make room for text
    cover.paste(logo, (lx, ly), logo)

    # Text — "Season X · Vol Y  |  Music / Beats"
    draw = ImageDraw.Draw(cover)
    season_vol = f"Season {season}  ·  Vol {volume}"
    font_large = best_font(44)
    font_small = best_font(32)

    # Season · Vol line
    bbox = draw.textbbox((0, 0), season_vol, font=font_large)
    tw = bbox[2] - bbox[0]
    tx = (COVER_SIZE[0] - tw) // 2
    ty = ly + logo.height + 20
    draw.text((tx + 2, ty + 2), season_vol, font=font_large, fill=(0, 0, 0, 180))
    draw.text((tx, ty), season_vol, font=font_large, fill=(255, 255, 255))

    # Album type line
    bbox2 = draw.textbbox((0, 0), label, font=font_small)
    tw2 = bbox2[2] - bbox2[0]
    tx2 = (COVER_SIZE[0] - tw2) // 2
    ty2 = ty + (bbox[3] - bbox[1]) + 10
    draw.text((tx2 + 2, ty2 + 2), label, font=font_small, fill=(0, 0, 0, 180))
    draw.text((tx2, ty2), label, font=font_small, fill=(200, 200, 200))

    return cover


# ── Main ─────────────────────────────────────────────────────────────────────

def main():
    volume_folders = [
        f for f in os.scandir(AUDIO_ROOT)
        if f.is_dir() and not f.name.startswith(".")
    ]

    generated = 0
    skipped = 0

    for vol_entry in sorted(volume_folders, key=lambda e: e.name):
        season  = parse_season(vol_entry.name)
        volume  = parse_volume(vol_entry.name)
        if volume is None:
            print(f"  ⚠ Could not parse volume from: {vol_entry.name}")
            skipped += 1
            continue

        hue_shift = HUE_SHIFTS.get(season, 0)

        album_entries = [
            e for e in os.scandir(vol_entry.path)
            if e.is_dir() and not e.name.startswith(".")
        ]

        for album_entry in album_entries:
            label = album_label(album_entry.name)
            if label is None:
                continue

            out_path = os.path.join(album_entry.path, OUTPUT_NAME)
            cover = make_cover(season, volume, label, hue_shift)
            cover.save(out_path, "JPEG", quality=92)
            print(f"  ✓ S{season} Vol {volume:>2} {label:<6}  →  {os.path.relpath(out_path, AUDIO_ROOT)}")
            generated += 1

    print(f"\nDone — {generated} covers generated, {skipped} folders skipped.")


if __name__ == "__main__":
    main()
