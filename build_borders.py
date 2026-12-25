from pathlib import Path
from PIL import Image, ImageDraw

OUT = Path("dist")
AQUA = (0, 168, 214)
DARK = (10, 28, 38)
GRID = (28, 72, 92)
ACCENT = (130, 232, 255)

GENRE_FOLDERS = [
    "3DS_Core",
    "3DS_JP_Patched",
    "DS_DSiWare",
    "GBA_Native",
    "O3DS_Ports",
]

SHORTCUT_TID_LOWS = [
    "0001",
    "0002",
    "0003",
]

def save_raw_bgr_border(img: Image.Image, path: Path) -> None:
    rgb = img.convert("RGB").resize((400, 240))
    raw = bytearray()
    for r, g, b in rgb.get_flattened_data():
        raw.extend((b, g, r))
    assert len(raw) == 288_000
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(raw)

def build_borders() -> None:
    bdir = OUT / "3ds/open_agb_firm/borders"
    for name in ("aria", "grid", "bezel"):
        img = Image.new("RGB", (400, 240), DARK)
        draw = ImageDraw.Draw(img)
        if name == "grid":
            for x in range(0, 400, 16):
                draw.line([(x, 0), (x, 239)], fill=GRID)
            for y in range(0, 240, 16):
                draw.line([(0, y), (399, y)], fill=GRID)
        elif name == "aria":
            draw.rectangle([4, 4, 395, 235], outline=AQUA, width=3)
            draw.rectangle([10, 10, 389, 229], outline=ACCENT, width=1)
        draw.rectangle([80, 40, 319, 199], fill=(0, 0, 0), outline=AQUA, width=2)
        save_raw_bgr_border(img, bdir / f"border_{name}.bin")

def build_badges() -> None:
    for genre in GENRE_FOLDERS:
        folder = OUT / "Badges" / genre
        folder.mkdir(parents=True, exist_ok=True)
        icon = Image.new("RGBA", (48, 48), (*DARK, 255))
        draw = ImageDraw.Draw(icon)
        draw.rounded_rectangle([2, 2, 45, 45], radius=8, outline=(*AQUA, 255), width=3)
        draw.rectangle([12, 18, 35, 30], fill=(*ACCENT, 255))
        icon.save(folder / "_seticon.png")

    shortcuts = OUT / "Badges" / "Shortcuts"
    shortcuts.mkdir(parents=True, exist_ok=True)
    for tid_low in SHORTCUT_TID_LOWS:
        tile = Image.new("RGBA", (64, 64), (*DARK, 255))
        draw = ImageDraw.Draw(tile)
        draw.rounded_rectangle([2, 2, 61, 61], radius=10, outline=(*AQUA, 255), width=4)
        draw.text((14, 26), tid_low, fill=(*ACCENT, 255))
        tile.save(shortcuts / f"{tid_low}.png")

if __name__ == "__main__":
    build_borders()
    build_badges()
    print("Generated 288,000-byte borders, 48x48 _seticon.png icons, and 64x64 badges in ./dist")
