import re
from pathlib import Path

import resvg_py

ROOT = Path(__file__).resolve().parents[2]
BRAND = ROOT / "assets" / "brand"
RES = ROOT / "android" / "app" / "src" / "main" / "res"
BLUE = "#0950C3"
WHITE = "#FFFFFF"
CX, CY = 12.0, 12.15
GLYPH_WIDTH = 20.6


def mark_path():
    svg = (BRAND / "car_mark.svg").read_text(encoding="utf-8")
    return re.search(r'\sd="([^"]+)"', svg).group(1)


def fmt(value):
    text = f"{value:.4f}".rstrip("0").rstrip(".")
    return text or "0"


def render_png(target, size, scale, background=None):
    tx = size / 2 - CX * scale
    ty = size / 2 - CY * scale
    fill = f'<rect width="{size}" height="{size}" fill="{background}"/>' if background else ""
    svg = (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 {size} {size}">'
        f"{fill}"
        f'<path transform="translate({fmt(tx)} {fmt(ty)}) scale({fmt(scale)})" fill="{WHITE}" fill-rule="evenodd" d="{mark_path()}"/>'
        "</svg>"
    )
    target.write_bytes(bytes(resvg_py.svg_to_bytes(svg_string=svg)))


def write_vector(target, size_dp, scale):
    offset_x = size_dp / 2 - CX * scale
    offset_y = size_dp / 2 - CY * scale
    xml = (
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<vector xmlns:android="http://schemas.android.com/apk/res/android"\n'
        f'    android:width="{size_dp}dp"\n'
        f'    android:height="{size_dp}dp"\n'
        f'    android:viewportWidth="{size_dp}"\n'
        f'    android:viewportHeight="{size_dp}"\n'
        '    android:tint="@color/splash_glyph">\n'
        "    <group\n"
        f'        android:translateX="{fmt(offset_x)}"\n'
        f'        android:translateY="{fmt(offset_y)}"\n'
        f'        android:scaleX="{fmt(scale)}"\n'
        f'        android:scaleY="{fmt(scale)}">\n'
        "        <path\n"
        '            android:fillColor="#FFFFFFFF"\n'
        '            android:fillType="evenOdd"\n'
        f'            android:pathData="{mark_path()}" />\n'
        "    </group>\n"
        "</vector>\n"
    )
    target.write_text(xml, encoding="utf-8", newline="\n")


def main():
    square_scale = 0.54 / GLYPH_WIDTH
    render_png(BRAND / "icon.png", 1024, 1024 * square_scale, BLUE)
    render_png(BRAND / "icon_play_512.png", 512, 512 * square_scale, BLUE)
    foreground_scale = 48 / GLYPH_WIDTH / (108 * 0.68) * 1024
    render_png(BRAND / "icon_foreground.png", 1024, foreground_scale)
    render_png(BRAND / "icon_monochrome.png", 1024, foreground_scale)
    write_vector(RES / "drawable" / "splash_icon.xml", 144, 5.0)
    write_vector(RES / "drawable" / "splash_icon_12.xml", 288, 7.0)


if __name__ == "__main__":
    main()
