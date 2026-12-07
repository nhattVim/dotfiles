#!/usr/bin/env python3
import concurrent.futures
import colorsys
import json
import os
import re
import subprocess
import sys


IMAGE_EXTS = {".jpg", ".jpeg", ".png", ".webp"}
HEX_RE = re.compile(r"#([0-9A-Fa-f]{6})")


def format_size(num_bytes: int) -> str:
    if num_bytes >= 1024 * 1024:
        return f"{num_bytes / (1024 * 1024):.1f} MB"
    return f"{max(1, round(num_bytes / 1024))} KB"


def hex_to_rgb01(hex_str: str):
    cleaned = hex_str.lstrip("#")
    return (
        int(cleaned[0:2], 16) / 255.0,
        int(cleaned[2:4], 16) / 255.0,
        int(cleaned[4:6], 16) / 255.0,
    )


def rgb01_to_hex(r: float, g: float, b: float) -> str:
    ri = max(0, min(255, round(r * 255)))
    gi = max(0, min(255, round(g * 255)))
    bi = max(0, min(255, round(b * 255)))
    return f"#{ri:02X}{gi:02X}{bi:02X}"


def build_palette_and_hue(raw_hexes):
    if not raw_hexes:
        return ["#BB9AF7", "#7AA2F7", "#E0AF68", "#24283B", "#16161E"], 0.0

    parsed = []
    for hx in raw_hexes:
        r, g, b = hex_to_rgb01(hx)
        h, l, s = colorsys.rgb_to_hls(r, g, b)
        parsed.append((hx.upper(), h, l, s))

    # Pick most vibrant color for primary & hue sorting
    by_vibrance = sorted(parsed, key=lambda x: (x[3] * (1.0 - abs(x[2] - 0.55))), reverse=True)
    accent = by_vibrance[0]
    hue_deg = round(accent[1] * 360.0, 2)

    # Sort by lightness descending and keep distinct entries after primary
    by_light = sorted(parsed, key=lambda x: x[2], reverse=True)
    primary = accent[0]
    if accent[2] < 0.38:
        r, g, b = colorsys.hls_to_rgb(accent[1], 0.66, max(accent[3], 0.58))
        primary = rgb01_to_hex(r, g, b)

    others = [item[0] for item in by_light if item[0] != accent[0] and item[0] != primary]
    secondary = others[0] if len(others) > 0 else rgb01_to_hex(*colorsys.hls_to_rgb((accent[1] + 0.08) % 1.0, 0.62, max(accent[3], 0.45)))
    tertiary = others[1] if len(others) > 1 else rgb01_to_hex(*colorsys.hls_to_rgb((accent[1] + 0.16) % 1.0, 0.72, max(accent[3], 0.40)))
    container = by_light[-2][0] if len(by_light) >= 2 else "#22273A"
    surface = by_light[-1][0] if len(by_light) >= 1 else "#161925"

    # Keep container & surface on the darker side if image was mostly bright
    for idx, val in enumerate([container, surface]):
        r, g, b = hex_to_rgb01(val)
        h, l, s = colorsys.rgb_to_hls(r, g, b)
        target_l = 0.28 if idx == 0 else 0.17
        if l > target_l + 0.12:
            nr, ng, nb = colorsys.hls_to_rgb(h, target_l, min(s, 0.45))
            if idx == 0:
                container = rgb01_to_hex(nr, ng, nb)
            else:
                surface = rgb01_to_hex(nr, ng, nb)

    return [primary, secondary, tertiary, container, surface], hue_deg


def inspect_image(path: str):
    stat_res = os.stat(path)
    ext = os.path.splitext(path)[1].lstrip(".").upper() or "IMG"

    width, height = 0, 0
    try:
        id_out = subprocess.check_output(
            ["identify", "-ping", "-format", "%w %h", path],
            stderr=subprocess.DEVNULL,
            timeout=4,
            text=True,
        ).strip()
        parts = id_out.split()
        if len(parts) >= 2:
            width = int(parts[0])
            height = int(parts[1])
    except Exception:
        pass

    raw_hexes = []
    try:
        mg_out = subprocess.check_output(
            ["magick", path, "-resize", "48x48!", "-colors", "5", "-unique-colors", "txt:-"],
            stderr=subprocess.DEVNULL,
            timeout=6,
            text=True,
        )
        for line in mg_out.splitlines():
            m = HEX_RE.search(line)
            if m:
                raw_hexes.append("#" + m.group(1).upper())
    except Exception:
        pass

    palette, hue_deg = build_palette_and_hue(raw_hexes)
    return {
        "mtime": int(stat_res.st_mtime),
        "size": int(stat_res.st_size),
        "sizeText": format_size(int(stat_res.st_size)),
        "ext": ext,
        "width": width,
        "height": height,
        "resolution": f"{width} x {height}" if width > 0 and height > 0 else "Unknown",
        "hue": hue_deg,
        "palette": palette,
    }


def main():
    if len(sys.argv) < 3:
        sys.exit(1)

    wall_dir = os.path.expanduser(sys.argv[1])
    cache_path = os.path.expanduser(sys.argv[2])

    existing = {}
    if os.path.exists(cache_path):
        try:
            with open(cache_path, "r", encoding="utf-8") as f:
                data = json.load(f)
                if isinstance(data, dict):
                    existing = data
        except Exception:
            existing = {}

    files = []
    if os.path.isdir(wall_dir):
        for root_dir, dirnames, filenames in os.walk(wall_dir):
            dirnames[:] = [d for d in dirnames if not d.startswith(".")]
            rel_depth = os.path.relpath(root_dir, wall_dir)
            if rel_depth != "." and rel_depth.count(os.sep) >= 1:
                dirnames[:] = []
            for name in filenames:
                if name.startswith("."):
                    continue
                if os.path.splitext(name)[1].lower() in IMAGE_EXTS:
                    files.append(os.path.join(root_dir, name))
    files.sort()

    result = {}
    to_process = []

    for path in files:
        try:
            st = os.stat(path)
        except OSError:
            continue
        cached = existing.get(path)
        if (
            isinstance(cached, dict)
            and cached.get("mtime") == int(st.st_mtime)
            and cached.get("size") == int(st.st_size)
            and isinstance(cached.get("palette"), list)
            and len(cached["palette"]) == 5
        ):
            result[path] = cached
        else:
            to_process.append(path)

    if to_process:
        with concurrent.futures.ThreadPoolExecutor(max_workers=6) as pool:
            future_map = {pool.submit(inspect_image, p): p for p in to_process}
            for fut in concurrent.futures.as_completed(future_map):
                p = future_map[fut]
                try:
                    result[p] = fut.result()
                except Exception:
                    pass

    os.makedirs(os.path.dirname(cache_path), exist_ok=True)
    tmp_path = cache_path + ".tmp"
    with open(tmp_path, "w", encoding="utf-8") as f:
        json.dump(result, f, separators=(",", ":"))
    os.replace(tmp_path, cache_path)
    print(json.dumps(result, separators=(",", ":")))


if __name__ == "__main__":
    main()
