"""Lays out TempoRun's App Store screenshots: a title in Sora above the app's screen, in the Lap colours.

Usage:
    python3 tools/store-screenshots.py <raw-screens-folder> <output-folder>

The raw folder holds simulator captures named after the SCREENS below (setup.png, search.png, ...),
taken on an iPhone 17 simulator (1206 x 2622). For each language, the output holds one PNG per screen
at each size App Store Connect takes for iPhones with Dynamic Island: 6.9" (1320 x 2868) and
6.3" (1206 x 2622). The PNGs have no alpha channel, which App Store Connect refuses. Needs Pillow.
"""
import pathlib
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

SIZES = {"6.9in": (1320, 2868), "6.3in": (1206, 2622)}
GROUND = (245, 244, 241)
INK = (19, 19, 22)
PINK = (250, 36, 60)
SORA = pathlib.Path(__file__).resolve().parent.parent / "site/public/fonts/Sora.ttf"

# Each screen with its title, in English and French. A title ends with the pink full stop.
SCREENS = [
    ("setup", {"en": "Set your stride", "fr": "Règle ta foulée"}),
    ("search", {"en": "Tempo measured on your iPhone", "fr": "Tempo mesuré sur ton iPhone"}),
    ("review", {"en": "A playlist on your beat", "fr": "Une playlist à ton rythme"}),
]

# The layout, in pixels of the 6.9" canvas; other sizes scale it by their width.
# Titles take at most two lines, so every screen starts at the same height and shows whole.
MARGIN = 110          # left and right margin of the title
TITLE_TOP = 220       # top of the title block
TITLE_SIZE = 116
LINE_GAP = 10
SCREEN_TOP = 640
SCREEN_BOTTOM = 130   # space left under the screen
RADIUS = 88
BASE_WIDTH = 1320


def sora(size: int) -> ImageFont.FreeTypeFont:
    font = ImageFont.truetype(str(SORA), size)
    font.set_variation_by_axes([620])
    return font


def wrap(text: str, font: ImageFont.FreeTypeFont, width: int) -> list[str]:
    """The title on one line if it fits, otherwise on two lines as even as possible."""
    words = text.split()
    if font.getlength(text + ".") <= width:
        return [text]
    splits = [(" ".join(words[:i]), " ".join(words[i:])) for i in range(1, len(words))]
    fitting = [pair for pair in splits if max(font.getlength(pair[0]), font.getlength(pair[1] + ".")) <= width]
    if not fitting:
        raise ValueError(f"Title too long for two lines: {text}")
    return list(min(fitting, key=lambda pair: max(font.getlength(pair[0]), font.getlength(pair[1] + "."))))


def compose(screen: Image.Image, title: str, size: tuple[int, int]) -> Image.Image:
    width, height = size
    k = width / BASE_WIDTH
    px = lambda value: round(value * k)
    canvas = Image.new("RGB", size, GROUND)
    draw = ImageDraw.Draw(canvas)

    font = sora(px(TITLE_SIZE))
    margin = px(MARGIN)
    lines = wrap(title, font, width - 2 * margin)
    ascent, descent = font.getmetrics()
    y = px(TITLE_TOP)
    for index, line in enumerate(lines):
        draw.text((margin, y), line, font=font, fill=INK)
        if index == len(lines) - 1:
            draw.text((margin + font.getlength(line), y), ".", font=font, fill=PINK)
        y += ascent + descent + px(LINE_GAP)

    top, radius = px(SCREEN_TOP), px(RADIUS)
    shot_height = height - top - px(SCREEN_BOTTOM)
    shot = screen.convert("RGB").resize((round(screen.width * shot_height / screen.height), shot_height), Image.LANCZOS)
    mask = Image.new("L", shot.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, shot.width - 1, shot.height - 1), radius, fill=255)

    x = (width - shot.width) // 2
    # A soft shadow and a thin edge so the light screen stands out from the light ground.
    pad = px(80)
    shadow = Image.new("L", (shot.width + 2 * pad, shot.height + 2 * pad), 0)
    ImageDraw.Draw(shadow).rounded_rectangle((pad, pad, pad + shot.width, pad + shot.height), radius, fill=70)
    shadow = shadow.filter(ImageFilter.GaussianBlur(px(36)))
    canvas.paste((0, 0, 0), (x - pad, top - px(60)), shadow)
    edge = Image.new("L", (shot.width + 4, shot.height + 4), 0)
    ImageDraw.Draw(edge).rounded_rectangle((0, 0, shot.width + 3, shot.height + 3), radius + 2, fill=255)
    canvas.paste((214, 211, 205), (x - 2, top - 2), edge)
    canvas.paste(shot, (x, top), mask)
    return canvas


def main() -> None:
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    raw, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
    for number, (name, titles) in enumerate(SCREENS, start=1):
        source = raw / f"{name}.png"
        if not source.exists():
            print(f"skipped {name}: no {source}")
            continue
        screen = Image.open(source)
        for language, title in titles.items():
            for label, size in SIZES.items():
                folder = out / language / label
                folder.mkdir(parents=True, exist_ok=True)
                target = folder / f"{number}-{name}.png"
                compose(screen, title, size).save(target, optimize=True)
                print(f"wrote {target}")


if __name__ == "__main__":
    main()
