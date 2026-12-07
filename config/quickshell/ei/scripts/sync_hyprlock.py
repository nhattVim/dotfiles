#!/usr/bin/env python3
import json
import os
import sys


def to_rgba(hex_color: str, fallback: str) -> str:
    cleaned = str(hex_color or "").strip().lstrip("#")
    if len(cleaned) == 6:
        return f"rgba({cleaned.lower()}ff)"
    if len(cleaned) == 8:
        return f"rgba({cleaned.lower()})"
    return fallback


def main():
    home = os.path.expanduser("~")
    cache_dir = os.path.join(home, ".cache", "ei")
    os.makedirs(cache_dir, exist_ok=True)

    wall_path = ""
    wall_json = os.path.join(cache_dir, "wallpaper.json")
    if os.path.exists(wall_json):
        try:
            with open(wall_json, "r", encoding="utf-8") as f:
                wall_path = str(json.load(f).get("currentWallpaper") or "")
        except Exception:
            wall_path = ""

    if not wall_path or not os.path.exists(wall_path):
        fallback_dir = os.path.join(home, "Pictures", "Wallpapers")
        if os.path.isdir(fallback_dir):
            for name in sorted(os.listdir(fallback_dir)):
                if os.path.splitext(name)[1].lower() in {".jpg", ".jpeg", ".png", ".webp"}:
                    wall_path = os.path.join(fallback_dir, name)
                    break

    # Optional CLI overrides from QML ThemeService:
    # bg surface surfaceContainer surfaceBright primary secondary foreground textDim border
    args = sys.argv[1:]
    colors = {
        "bg": to_rgba(args[0] if len(args) > 0 else "#050505", "rgba(050505ff)"),
        "surface": to_rgba(args[1] if len(args) > 1 else "#0e1017", "rgba(0e1017ff)"),
        "surface_container": to_rgba(args[2] if len(args) > 2 else "#161925", "rgba(161925ff)"),
        "surface_bright": to_rgba(args[3] if len(args) > 3 else "#22273a", "rgba(22273aff)"),
        "primary": to_rgba(args[4] if len(args) > 4 else "#bb9af7", "rgba(bb9af7ff)"),
        "secondary": to_rgba(args[5] if len(args) > 5 else "#7aa2f7", "rgba(7aa2f7ff)"),
        "foreground": to_rgba(args[6] if len(args) > 6 else "#a9b1d6", "rgba(a9b1d6ff)"),
        "text_dim": to_rgba(args[7] if len(args) > 7 else "#636d9c", "rgba(636d9cff)"),
        "border": to_rgba(args[8] if len(args) > 8 else "#24293d", "rgba(24293dff)"),
        "text_bright": "rgba(ffffffff)",
        "danger": "rgba(ff5555ff)",
        "warning": "rgba(ffb86cff)",
        "success": "rgba(50fa7bff)",
    }

    lines = [
        f"$wall_path = {wall_path}",
    ]
    for key, val in colors.items():
        lines.append(f"${key} = {val}")

    out_path = os.path.join(cache_dir, "hyprlock-colors.conf")
    tmp_path = out_path + ".tmp"
    with open(tmp_path, "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")
    os.replace(tmp_path, out_path)


if __name__ == "__main__":
    main()
