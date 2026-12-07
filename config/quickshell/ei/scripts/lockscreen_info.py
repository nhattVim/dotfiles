#!/usr/bin/env python3
import json
import os
import socket
import subprocess
import sys


WEATHER_ICONS = {
    0: "󰖙",
    1: "󰖕",
    2: "󰖕",
    3: "󰖐",
    45: "󰖑",
    48: "󰖑",
    51: "󰖗",
    53: "󰖗",
    55: "󰖗",
    61: "󰖖",
    63: "󰖖",
    65: "󰖖",
    80: "󰖖",
    81: "󰖖",
    82: "󰖖",
    95: "󰖓",
    96: "󰖓",
    99: "󰖓",
}


def weather_and_battery() -> str:
    parts = []
    weather_file = os.path.expanduser("~/.cache/ei/weather.json")
    if os.path.exists(weather_file):
        try:
            with open(weather_file, "r", encoding="utf-8") as f:
                data = json.load(f)
            city = data.get("location", {}).get("city", "")
            cur = data.get("weather", {}).get("current", {})
            temp = cur.get("temperature_2m")
            code = int(cur.get("weather_code", 0) or 0)
            icon = WEATHER_ICONS.get(code, "󰖕")
            if temp is not None:
                label = f"{icon}  {round(float(temp))}°C"
                if city:
                    label += f" • {city}"
                parts.append(label)
        except Exception:
            pass

    bat_dir = "/sys/class/power_supply/BAT1"
    if not os.path.isdir(bat_dir):
        bat_dir = "/sys/class/power_supply/BAT0"
    if os.path.isdir(bat_dir):
        try:
            with open(os.path.join(bat_dir, "capacity"), "r", encoding="utf-8") as f:
                cap = int(f.read().strip())
            with open(os.path.join(bat_dir, "status"), "r", encoding="utf-8") as f:
                status = f.read().strip()
            b_icon = "󰂄" if status == "Charging" else ("󰁹" if cap >= 85 else ("󰂀" if cap >= 50 else ("󰁽" if cap >= 20 else "󰁺")))
            parts.append(f"{b_icon} {cap}%")
        except Exception:
            pass

    return "   |   ".join(parts) if parts else "󰍹  Arch Linux"


def uptime_text() -> str:
    try:
        with open("/proc/uptime", "r", encoding="utf-8") as f:
            sec = float(f.read().split()[0])
        mins = int(sec // 60)
        days, rem = divmod(mins, 1440)
        hrs, m = divmod(rem, 60)
        if days > 0:
            up = f"{days}d {hrs}h"
        elif hrs > 0:
            up = f"{hrs}h {m}m"
        else:
            up = f"{max(1, m)}m"
        return f"󰍹  Hyprland  •  up {up}"
    except Exception:
        return "󰍹  Hyprland Session"


def host_text() -> str:
    user = os.environ.get("USER", "user")
    host = socket.gethostname()
    return f"󰌌  {user}@{host}"


def media_text() -> str:
    try:
        names = subprocess.check_output(
            ["busctl", "--user", "list", "--no-legend"],
            stderr=subprocess.DEVNULL,
            timeout=0.5,
            text=True,
        ).splitlines()
        players = [
            line.split()[0]
            for line in names
            if line.startswith("org.mpris.MediaPlayer2.")
        ]
        for svc in players:
            status_out = subprocess.check_output(
                ["busctl", "--user", "get-property", svc, "/org/mpris/MediaPlayer2", "org.mpris.MediaPlayer2.Player", "PlaybackStatus"],
                stderr=subprocess.DEVNULL,
                timeout=0.5,
                text=True,
            ).strip()
            if '"Playing"' in status_out:
                meta_out = subprocess.check_output(
                    ["gdbus", "call", "--session", "--dest", svc, "--object-path", "/org/mpris/MediaPlayer2", "--method", "org.freedesktop.DBus.Properties.Get", "org.mpris.MediaPlayer2.Player", "Metadata"],
                    stderr=subprocess.DEVNULL,
                    timeout=0.5,
                    text=True,
                )
                import re
                m = re.search(r"'xesam:title':\s*<'([^']+)'>", meta_out)
                if m:
                    title = m.group(1)
                    if len(title) > 40:
                        title = title[:37] + "..."
                    return f"󰎆  {title}"
    except Exception:
        pass
    return "󰌾  Type password and press Enter to unlock"


def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else "weather_bat"
    if mode == "weather_bat":
        print(weather_and_battery())
    elif mode == "uptime":
        print(uptime_text())
    elif mode == "host":
        print(host_text())
    elif mode == "media":
        print(media_text())


if __name__ == "__main__":
    main()
