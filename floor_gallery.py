"""Render the README gallery from the existing terrain PNGs with Pillow. See docs/development.md."""
import argparse
from pathlib import Path
from tempfile import NamedTemporaryFile

try:
    from PIL import Image, ImageDraw, ImageFont
except ModuleNotFoundError as exc:
    raise SystemExit("Install Pillow with: python3 -m pip install 'Pillow>=9.2'") from exc

ROOT = Path(__file__).resolve().parent
OUTPUT = ROOT / "docs/images/floors.png"
FONT = ROOT / "docs/fonts/Roboto-Regular.ttf"
FLOORS = (
    ("polished-concrete", "Polished concrete"),
    ("cleanroom", "Cleanroom"),
    ("esd-ceramic", "ESD ceramic"),
    ("heavy-steel", "Heavy steel"),
    ("space-alloy", "Space alloy"),
    ("carbon-composite", "Carbon composite"),
    ("space-factory", "Space factory"),
    ("multifunctional", "Multifunctional"),
    ("monolith", "Monolith"),
)
WIDTH, HEIGHT = 448, 264
GAP, CAPTION, COLUMNS = 12, 56, 3
SIZE = 33


def crop(floor_id):
    path = ROOT / "graphics/terrain" / (floor_id + ".png")
    with Image.open(path) as image:
        w, h = image.size
        if w < WIDTH or h < HEIGHT:
            raise ValueError(f"Texture too small: {path}")
        x, y = (w - WIDTH) // 2, (h - HEIGHT) // 2
        return image.crop((x, y, x + WIDTH, y + HEIGHT)).convert("RGB")


def render(font_path, output):
    font = ImageFont.truetype(str(font_path), SIZE)
    rows = (len(FLOORS) + COLUMNS - 1) // COLUMNS
    width = GAP + COLUMNS * (WIDTH + GAP)
    height = GAP + rows * (HEIGHT + CAPTION + GAP)
    board = Image.new("RGB", (width, height), (25, 29, 33))
    draw = ImageDraw.Draw(board)
    for index, (floor_id, caption) in enumerate(FLOORS):
        row, col = divmod(index, COLUMNS)
        x = GAP + col * (WIDTH + GAP)
        y = GAP + row * (HEIGHT + CAPTION + GAP)
        board.paste(crop(floor_id), (x, y))
        baseline = (x + 2, y + HEIGHT + 43)
        left, top, right, bottom = draw.textbbox(baseline, caption, font=font, anchor="ls")
        if left < x or right > x + WIDTH or top < y + HEIGHT or bottom > y + HEIGHT + CAPTION:
            raise ValueError(f"Caption does not fit: {caption}")
        draw.text(baseline, caption, font=font, fill=(240, 241, 240), anchor="ls")

    output.parent.mkdir(parents=True, exist_ok=True)
    with NamedTemporaryFile(dir=output.parent, suffix=".png", delete=False) as tmp:
        target = Path(tmp.name)
    try:
        board.save(target, format="PNG")
        target.chmod(0o644)
        target.replace(output)
    finally:
        target.unlink(missing_ok=True)
    print(f"Rendered {output} with {font_path}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--font", type=Path, default=FONT, help="Local font file (default: docs/fonts/Roboto-Regular.ttf)")
    parser.add_argument("--output", type=Path, default=OUTPUT, help="Destination PNG")
    args = parser.parse_args()
    if not args.font.is_file():
        parser.error(f"Font not found: {args.font}. Specify a local file with --font.")
    render(args.font, args.output)
