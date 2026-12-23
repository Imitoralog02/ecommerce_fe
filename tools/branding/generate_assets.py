"""Export platform-sized branding from the approved imagegen artwork.

Run from the repository with Python 3 and Pillow. This only trims transparent
padding, scales the artwork and lays it on native icon/splash backgrounds.
The original neora-mark.png is never modified.
"""
from pathlib import Path
import json

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
BACKGROUND = "#FAF9F6"
OLIVE = "#566349"
SOURCE = ROOT / "assets/branding/neora-mark.png"
original = Image.open(SOURCE).convert("RGBA")
bounds = original.getchannel("A").point(lambda alpha: 255 if alpha > 8 else 0).getbbox()
if bounds is None:
    raise ValueError("The source logo is empty")
mark = original.crop(bounds)


def save(image, relative):
    target = (ROOT / relative).resolve()
    target.relative_to(ROOT)
    target.parent.mkdir(parents=True, exist_ok=True)
    image.save(target)


def place_mark(canvas, width, center):
    height = round(width * mark.height / mark.width)
    scaled = mark.resize((width, height), Image.Resampling.LANCZOS)
    canvas.alpha_composite(scaled, (round(center[0] - width / 2), round(center[1] - height / 2)))


def icon(size, fraction=0.60, transparent=False):
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0) if transparent else BACKGROUND)
    place_mark(canvas, round(size * fraction), (size / 2, size / 2))
    return canvas if transparent else canvas.convert("RGB")


def launch_lockup(scale):
    size = round(216 * scale)
    canvas = Image.new("RGBA", (size, size))
    place_mark(canvas, round(120 * scale), (size / 2, round(76 * scale)))
    font = ImageFont.truetype(str(ROOT / "assets/fonts/NotoSerif.ttf"), round(26 * scale))
    draw = ImageDraw.Draw(canvas)
    text = "NÉORA"
    spacing = 3 * scale
    width = sum(draw.textlength(letter, font=font) for letter in text) + spacing * (len(text) - 1)
    x = (size - width) / 2
    for letter in text:
        draw.text((x, 164 * scale), letter, font=font, fill=OLIVE, anchor="lm")
        x += draw.textlength(letter, font=font) + spacing
    return canvas


save(icon(1024), "assets/branding/neora-app-icon.png")
save(launch_lockup(3), "assets/branding/neora-launch-lockup.png")

res = Path("android/app/src/main/res")
for density, scale in {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}.items():
    save(icon(round(48 * scale)), res / f"mipmap-{density}/ic_launcher.png")
    save(launch_lockup(scale), res / f"drawable-{density}/neora_launch.png")
    save(icon(round(288 * scale), fraction=0.50, transparent=True), res / f"drawable-{density}/neora_splash_icon.png")
save(icon(432, fraction=0.46, transparent=True), res / "drawable-nodpi/neora_launcher_foreground.png")

for folder in ["ios/Runner/Assets.xcassets/AppIcon.appiconset", "macos/Runner/Assets.xcassets/AppIcon.appiconset"]:
    directory = ROOT / folder
    metadata = json.loads((directory / "Contents.json").read_text(encoding="utf-8"))
    for entry in metadata["images"]:
        if "filename" not in entry:
            continue
        size = round(float(entry["size"].split("x")[0]) * float(entry["scale"].removesuffix("x")))
        save(icon(size), Path(folder) / entry["filename"])
for scale, name in [(1, "LaunchImage.png"), (2, "LaunchImage@2x.png"), (3, "LaunchImage@3x.png")]:
    save(launch_lockup(scale), Path("ios/Runner/Assets.xcassets/LaunchImage.imageset") / name)

save(icon(32), "web/favicon.png")
for size in [192, 512]:
    save(icon(size), f"web/icons/Icon-{size}.png")
    save(icon(size, fraction=0.50), f"web/icons/Icon-maskable-{size}.png")
icon(256).save(ROOT / "windows/runner/resources/app_icon.ico", format="ICO", sizes=[(s, s) for s in [16, 24, 32, 48, 64, 128, 256]])
print("Exported NÉORA launcher icons and native launch assets.")
