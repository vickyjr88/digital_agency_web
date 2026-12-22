"""Makes Google Play listing images from raw app screenshots.

Each screenshot goes into a phone frame on the Volt254 background with a short headline.
Output is 1080x1920 PNG (9:16), which Play accepts for phone screenshots.

    python3 listing_graphics.py SCREENSHOTS_DIR OUT_DIR

Needs Pillow. Screenshots are matched by file name (see SCREENS below); missing ones are skipped.
"""

import os
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

W, H = 1080, 1920
INK = (11, 13, 18)
VOLT = (230, 255, 43)
WHITE = (255, 255, 255)
MUTED = (170, 176, 190)
HERE = os.path.dirname(os.path.abspath(__file__))
BOLD = os.path.join(HERE, "fonts", "InterDisplay-ExtraBold.otf")
MEDIUM = os.path.join(HERE, "fonts", "Inter-Medium.otf")

# file name start -> (headline, the words in it to colour volt, sub line)
SCREENS = [
    ("01-shop", "Shop Kenyan stores in one app", "Kenyan stores", "New arrivals from local shops, all in one place"),
    ("02-product", "Pick your size, see the price", "size", "Options, photos and prices before you order"),
    ("03-cart", "Order on WhatsApp in a tap", "WhatsApp", "The store confirms price and delivery with you"),
    ("05-stores", "Every store, one tap away", "store", "Browse each shop's own catalogue"),
    ("06-car-hire", "Hire a car in Kenya", "car", "Daily rates, with or without a driver"),
    ("07-stays", "Book a short stay", "short stay", "Apartments and homes for a few nights"),
    ("08-saved", "Keep your favourites", "favourites", "Save products and find them on any phone you sign in on"),
]


def font(path, size):
    return ImageFont.truetype(path, size)


def background():
    img = Image.new("RGB", (W, H), INK)
    glow = Image.new("RGB", (W, H), INK)
    d = ImageDraw.Draw(glow)
    d.ellipse((W * 0.15, H * 0.42, W * 0.85, H * 0.95), fill=(70, 82, 10))
    glow = glow.filter(ImageFilter.GaussianBlur(220))
    return Image.blend(img, glow, 0.9)


def wrap(text, fnt, width, draw):
    words, lines, line = text.split(), [], ""
    for word in words:
        trial = f"{line} {word}".strip()
        if draw.textlength(trial, font=fnt) <= width:
            line = trial
        else:
            lines.append(line)
            line = word
    lines.append(line)
    return lines


def headline(draw, text, accent, top):
    fnt = font(BOLD, 80)
    lines = wrap(text, fnt, W - 110, draw)
    y = top
    for line in lines:
        x = (W - draw.textlength(line, font=fnt)) / 2
        # colour the accent words volt, the rest white
        start = line.find(accent) if accent else -1
        if start < 0:
            draw.text((x, y), line, font=fnt, fill=WHITE)
        else:
            before, rest = line[:start], line[start + len(accent):]
            draw.text((x, y), before, font=fnt, fill=WHITE)
            x += draw.textlength(before, font=fnt)
            draw.text((x, y), accent, font=fnt, fill=VOLT)
            x += draw.textlength(accent, font=fnt)
            draw.text((x, y), rest, font=fnt, fill=WHITE)
        y += 94
    return y


def rounded(img, radius):
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, *img.size), radius, fill=255)
    out = Image.new("RGBA", img.size)
    out.paste(img, (0, 0), mask)
    return out


def phone(shot, height):
    """The screenshot inside a dark phone body, with a shadow."""
    screen_h = height
    screen_w = round(shot.width * screen_h / shot.height)
    screen = rounded(shot.convert("RGB").resize((screen_w, screen_h), Image.LANCZOS), 46)
    bezel = 18
    body = Image.new("RGBA", (screen_w + bezel * 2, screen_h + bezel * 2), (0, 0, 0, 0))
    ImageDraw.Draw(body).rounded_rectangle((0, 0, *body.size), 64, fill=(28, 30, 36, 255), outline=(60, 64, 74, 255), width=3)
    body.alpha_composite(screen, (bezel, bezel))
    # camera dot
    ImageDraw.Draw(body).ellipse((body.width / 2 - 9, bezel + 16, body.width / 2 + 9, bezel + 34), fill=(10, 10, 12, 255))
    return body


def make(shot_path, text, accent, sub, out_path):
    img = background().convert("RGBA")
    draw = ImageDraw.Draw(img)
    y = headline(draw, text, accent, 120)
    sub_font = font(MEDIUM, 40)
    for line in wrap(sub, sub_font, W - 180, draw):
        draw.text(((W - draw.textlength(line, font=sub_font)) / 2, y + 14), line, font=sub_font, fill=MUTED)
        y += 52
    top = y + 64
    body = phone(Image.open(shot_path), H - top - 36 - 80)
    shadow = Image.new("RGBA", img.size, (0, 0, 0, 0))
    x = (W - body.width) // 2
    ImageDraw.Draw(shadow).rounded_rectangle((x + 10, top + 30, x + body.width + 10, top + body.height + 30), 64, fill=(0, 0, 0, 150))
    img.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(30)))
    img.alpha_composite(body, (x, top))
    img.convert("RGB").save(out_path, "PNG", optimize=True)


def main(src, out):
    os.makedirs(out, exist_ok=True)
    files = sorted(f for f in os.listdir(src) if f.lower().endswith(".png"))
    made = 0
    for key, text, accent, sub in SCREENS:
        match = next((f for f in files if f.startswith(key)), None)
        if not match:
            print(f"skipped {key}: no screenshot")
            continue
        target = os.path.join(out, f"{key}-listing.png")
        make(os.path.join(src, match), text, accent, sub, target)
        made += 1
        print("made", target)
    print(f"{made} images in {out}")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    main(sys.argv[1], sys.argv[2])
