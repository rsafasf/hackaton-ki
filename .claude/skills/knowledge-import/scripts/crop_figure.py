"""Makes an insertable figure from a page or slide image, or masks part of a figure (SKILL.md step 4).

Usage:
  python crop_figure.py images.json <source.png> <id> --slide N [--box x0,y0,x1,y1] [--mask x0,y0,x1,y1 ...]

- <source.png>: a page render (pages/pNN.png), a slide picture (images/slideN_k.png) or an existing figure.
- <id>: the figure id to write, e.g. p12_diagram.png (letters, digits, _ . - only); the figure is saved
  next to the manifest in figures/<id> and added to (or replaced in) images.json "figures".
- --box: the region to keep, as fractions of the source width and height (0,0 = top left), e.g.
  0.05,0.20,0.95,0.70. Omitted: the whole source.
- --mask: regions to cover with a solid grey box (fractions of the kept region), for personal data or
  credentials the picture shows (names, emails, phones, order or tracking numbers, logins). A solid box,
  not a blur: blurred text can sometimes be read back. Repeat for each region. The figure is then
  marked "masked": true and the preview lists it.
"""
import argparse
import json
import os
import re

from PIL import Image, ImageDraw


def box(value):
    parts = [float(x) for x in value.split(",")]
    if len(parts) != 4 or not all(0 <= x <= 1 for x in parts) or parts[0] >= parts[2] or parts[1] >= parts[3]:
        raise argparse.ArgumentTypeError("expected x0,y0,x1,y1 as fractions between 0 and 1, x0 < x1 and y0 < y1")
    return parts


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("manifest")
    ap.add_argument("source")
    ap.add_argument("id")
    ap.add_argument("--slide", type=int, required=True)
    ap.add_argument("--box", type=box)
    ap.add_argument("--mask", type=box, action="append", default=[])
    a = ap.parse_args()
    if not re.fullmatch(r"[A-Za-z0-9_.\-]+", a.id):
        ap.error("the id may only hold letters, digits, _ . -")

    im = Image.open(a.source).convert("RGB")
    if a.box:
        w, h = im.size
        im = im.crop((int(a.box[0] * w), int(a.box[1] * h), int(a.box[2] * w), int(a.box[3] * h)))
    w, h = im.size
    draw = ImageDraw.Draw(im)
    for b in a.mask:
        draw.rectangle((int(b[0] * w), int(b[1] * h), int(b[2] * w), int(b[3] * h)), fill=(200, 200, 200))

    fig_dir = os.path.join(os.path.dirname(os.path.abspath(a.manifest)), "figures")
    os.makedirs(fig_dir, exist_ok=True)
    path = os.path.join(fig_dir, a.id if a.id.lower().endswith((".png", ".jpg", ".jpeg")) else a.id + ".png")
    im.save(path)
    with open(a.manifest) as f:
        man = json.load(f)
    fig_id = os.path.basename(path)
    entry = {"id": fig_id, "slide": a.slide, "path": path, "width": w, "height": h}
    if a.mask:
        entry["masked"] = True
    man["figures"] = [x for x in man.get("figures") or [] if x["id"] != fig_id] + [entry]
    with open(a.manifest, "w") as f:
        json.dump(man, f, indent=1)
    print("%s (%dx%d%s)" % (path, w, h, ", masked" if a.mask else ""))


if __name__ == "__main__":
    main()
