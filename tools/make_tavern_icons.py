#!/usr/bin/env python3
"""Draws the four tavern helper icons (#120) into assets/icon/items/: warrior, healer, builder, porter.
Plain low-poly shapes on 128 px transparent canvases, a placeholder until the owner supplies art. Needs Pillow."""

from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / "assets" / "icon" / "items"
S = 4  # draw at 4x, then shrink for smooth edges
SKIN, HAIR, HIDE, DARK, WOOD = "#e2b48a", "#4a3220", "#b07a45", "#3a2a1c", "#8a5a30"


def head(d: ImageDraw.ImageDraw, tint: str) -> None:
	d.polygon([(34, 118), (38, 74), (90, 74), (94, 118)], fill=tint)  # body
	d.ellipse((42, 20, 86, 72), fill=SKIN)
	d.polygon([(40, 44), (46, 14), (82, 14), (88, 44), (64, 30)], fill=HAIR)
	d.ellipse((54, 44, 60, 50), fill=DARK)
	d.ellipse((68, 44, 74, 50), fill=DARK)


def warrior(d: ImageDraw.ImageDraw) -> None:
	head(d, HIDE)
	d.line((104, 8, 104, 122), fill=WOOD, width=6)  # spear
	d.polygon([(104, 0), (98, 20), (110, 20)], fill="#cfd3d6")
	d.ellipse((6, 66, 52, 118), fill=WOOD, outline=DARK, width=3)  # shield
	d.ellipse((22, 84, 36, 100), fill="#cfd3d6")


def healer(d: ImageDraw.ImageDraw) -> None:
	head(d, "#6f9a4a")
	d.ellipse((6, 78, 50, 122), fill="#f4f0e4", outline=DARK, width=3)  # herb bundle with a red cross
	d.rectangle((24, 86, 32, 114), fill="#c23a2e")
	d.rectangle((14, 96, 42, 104), fill="#c23a2e")
	d.polygon([(100, 110), (92, 70), (112, 70)], fill="#5f8a3a")  # leaf staff
	d.line((102, 70, 102, 124), fill=WOOD, width=5)


def builder(d: ImageDraw.ImageDraw) -> None:
	head(d, "#8a7a5a")
	d.line((100, 40, 100, 122), fill=WOOD, width=8)  # hammer
	d.rectangle((84, 28, 118, 48), fill="#8d9296", outline=DARK, width=3)
	d.polygon([(10, 84), (50, 84), (46, 120), (14, 120)], fill=HIDE, outline=DARK)  # trap bundle
	d.line((14, 96, 46, 96), fill=DARK, width=3)


def porter(d: ImageDraw.ImageDraw) -> None:
	d.polygon([(34, 118), (38, 74), (90, 74), (94, 118)], fill=HIDE)
	d.ellipse((42, 24, 86, 76), fill=SKIN)
	d.polygon([(40, 48), (46, 18), (82, 18), (88, 48), (64, 34)], fill=HAIR)
	d.ellipse((54, 48, 60, 54), fill=DARK)
	d.ellipse((68, 48, 74, 54), fill=DARK)
	d.polygon([(14, 100), (24, 40), (104, 40), (114, 100), (64, 122)], fill="#c9a66b", outline=DARK)  # sack on the back
	d.polygon([(40, 40), (64, 22), (88, 40)], fill="#c9a66b", outline=DARK)
	d.line((46, 70, 82, 70), fill=DARK, width=4)


def main() -> None:
	for name, draw in {"warrior": warrior, "healer": healer, "builder": builder, "porter": porter}.items():
		image = Image.new("RGBA", (128 * S, 128 * S), (0, 0, 0, 0))
		scaled = ImageDraw.Draw(image)

		class Big:  # forwards every drawing call with coordinates and widths scaled up
			def __getattr__(self, call):
				def run(xy, **kw):
					flat = [v * S for p in xy for v in (p if isinstance(p, tuple) else (p,))]
					if "width" in kw:
						kw["width"] *= S
					getattr(scaled, call)(flat if call in ("line", "rectangle", "ellipse") else [(flat[i], flat[i + 1]) for i in range(0, len(flat), 2)], **kw)
				return run

		draw(Big())
		image.resize((128, 128), Image.LANCZOS).save(OUT / f"helper_{name}.png")


if __name__ == "__main__":
	main()
