"""Extracts a .pptx for the knowledge-import skill: slide text, tables, charts, SmartArt, speaker
notes and pictures, plus the image manifest the quality check uses to prove every image was read.

Usage: python pptx_extract.py deck.pptx out_dir
Writes:
- out_dir/slides.md: one section per slide, text in reading order (top to bottom, left to right),
  "(HIDDEN: possibly outdated)" on slides hidden in the deck, and an [image: path] line for every
  content image to Read;
- out_dir/images/slide<N>_<k>.<ext>: the content images (TIFF/BMP converted to PNG);
- out_dir/images.json: { "file", "slides", "hidden": [N...], "images": [ { "id", "slide", "path",
  "status", "width", "height", "shownWidth", "shownHeight", "lowRes" (stored at its display size or below) } ] }.
  status: "content" (must be read), "repeated" (the same picture on 3+ slides: a logo or a
  pictogram; read once), "icon" (shown smaller than 120x80 px), "unreadable" (WMF/EMF: export the
  slide as an image to read it).
  "figures": the content pictures that can be inserted in an element's rich text (![alt](img:<id>),
  SKILL.md step 4), same ids; crop_figure.py adds crops of a slide region.
Prints a summary, with a warning when the images look compressed (use the original file then).
"""
import collections
import hashlib
import io
import json
import os
import re
import sys

from pptx import Presentation
from pptx.enum.shapes import MSO_SHAPE_TYPE

EMU_PX = 914400 / 96
READABLE = {"png", "jpg", "jpeg", "gif", "webp"}
R_EMBED = "{http://schemas.openxmlformats.org/officeDocument/2006/relationships}embed"


def ordered(shapes):
    """Shapes in reading order; a group is read as a block at its own position."""
    return sorted(shapes, key=lambda s: (round((s.top or 0) / 182880), s.left or 0))


def walk(shapes):
    for shape in ordered(shapes):
        if shape.shape_type == MSO_SHAPE_TYPE.GROUP:
            yield from walk(shape.shapes)
        else:
            yield shape


def blobs(shape, part):
    """Every picture a shape carries: pictures, picture placeholders and picture fills."""
    seen = set()
    for blip in shape._element.iter("{http://schemas.openxmlformats.org/drawingml/2006/main}blip"):
        rid = blip.get(R_EMBED)
        if rid and rid not in seen:
            seen.add(rid)
            try:
                img = part.related_part(rid)
                yield img.blob, (img.partname.ext or "png").lower()
            except (KeyError, AttributeError):
                continue


def smartart_text(shape, part):
    m = re.search(r'r:dm="([^"]+)"', shape._element.xml)
    if not m:
        return []
    try:
        data = part.related_part(m.group(1)).blob.decode("utf8", "ignore")
    except KeyError:
        return []
    return [t for t in re.findall(r"<a:t>([^<]*)</a:t>", data) if t.strip()]


def chart_lines(chart):
    lines = []
    try:
        cats = list(chart.plots[0].categories)
        for plot in chart.plots:
            for s in plot.series:
                vals = ", ".join("%s: %s" % (c, v) for c, v in zip(cats, s.values))
                lines.append("Chart series %s: %s" % (s.name, vals))
    except Exception:
        lines.append("Chart (values not readable)")
    return lines


def main(src, out):
    img_dir = os.path.abspath(os.path.join(out, "images"))
    os.makedirs(img_dir, exist_ok=True)
    prs = Presentation(src)

    # First pass: how many slides use each picture (logos and pictograms repeat).
    on_slides = collections.defaultdict(set)
    for n, slide in enumerate(prs.slides, start=1):
        for shape in walk(slide.shapes):
            for blob, _ in blobs(shape, slide.part):
                on_slides[hashlib.md5(blob).hexdigest()].add(n)

    lines = ["# " + os.path.basename(src), ""]
    manifest, hidden, written = [], [], {}
    for n, slide in enumerate(prs.slides, start=1):
        is_hidden = slide._element.get("show") == "0"
        if is_hidden:
            hidden.append(n)
        lines += ["## Slide %d%s" % (n, " (HIDDEN: possibly outdated)" if is_hidden else ""), ""]
        k = 0
        for shape in walk(slide.shapes):
            if shape.has_text_frame and shape.text_frame.text.strip():
                lines += [p for p in shape.text_frame.text.splitlines() if p.strip()]
            if getattr(shape, "has_table", False) and shape.has_table:
                for row in shape.table.rows:
                    lines.append("| " + " | ".join(c.text.strip().replace("\n", " / ") for c in row.cells) + " |")
            if getattr(shape, "has_chart", False) and shape.has_chart:
                lines += chart_lines(shape.chart)
            sa = smartart_text(shape, slide.part)
            if sa:
                lines.append("Diagram (SmartArt): " + " / ".join(sa))
            for blob, ext in blobs(shape, slide.part):
                k += 1
                h = hashlib.md5(blob).hexdigest()
                sw, sh = round((shape.width or 0) / EMU_PX), round((shape.height or 0) / EMU_PX)
                try:
                    from PIL import Image
                    im = Image.open(io.BytesIO(blob))
                    w, ht = im.size
                except Exception:
                    im, w, ht = None, 0, 0
                if len(on_slides[h]) >= 3:
                    status = "repeated"
                elif sw < 120 or sh < 80:
                    status = "icon"
                elif ext not in READABLE and im is None:
                    status = "unreadable"
                else:
                    status = "content"
                path = None
                if h in written:
                    path = written[h]
                elif status in ("content", "repeated", "unreadable"):
                    if ext not in READABLE and im is not None:
                        ext = "png"
                        buf = io.BytesIO()
                        im.convert("RGB").save(buf, "PNG")
                        blob = buf.getvalue()
                    path = os.path.join(img_dir, "slide%d_%d.%s" % (n, k, ext))
                    with open(path, "wb") as f:
                        f.write(blob)
                    written[h] = path
                first = path is not None and os.path.basename(path).startswith("slide%d_" % n)
                if status == "content" or (status == "repeated" and first):
                    lines.append("[image: %s]" % path)
                elif status == "unreadable":
                    lines.append("[image not readable (%s): export slide %d as a picture]" % (ext, n))
                if status != "icon" and (status != "repeated" or first):
                    manifest.append({"id": os.path.basename(path) if path else "slide%d_%d.%s" % (n, k, ext),
                                     "slide": n, "path": path, "status": status, "width": w, "height": ht,
                                     "shownWidth": sw, "shownHeight": sh, "lowRes": bool(w and sw and w <= 1.05 * sw)})
        if slide.has_notes_slide and slide.notes_slide.notes_text_frame.text.strip():
            lines += ["", "Notes: " + slide.notes_slide.notes_text_frame.text.strip()]
        lines.append("")
    with open(os.path.join(out, "slides.md"), "w") as f:
        f.write("\n".join(lines))
    with open(os.path.join(out, "images.json"), "w") as f:
        figures = [{"id": i["id"], "slide": i["slide"], "path": i["path"], "width": i["width"], "height": i["height"]}
                   for i in manifest if i["status"] == "content" and i["path"] and i["width"]]
        json.dump({"file": os.path.basename(src), "slides": len(prs.slides), "hidden": hidden, "images": manifest,
                   "figures": figures}, f, indent=1)

    c = collections.Counter(i["status"] for i in manifest)
    content = [i for i in manifest if i["status"] == "content"]
    low = [i for i in content if i["lowRes"]]
    print(os.path.join(out, "slides.md"))
    print("%d slides; hidden (possibly outdated): %s" % (len(prs.slides), ", ".join(map(str, hidden)) or "none"))
    print("Images to read: %d content, %d repeated (read once), %d unreadable" % (c["content"], c["repeated"], c["unreadable"]))
    if len(content) >= 10 and len(low) * 2 > len(content):
        print("WARNING: %d of %d content images are stored at their display size or below: the file looks compressed "
              "and small screenshots may be illegible. "
              "Use the original (uncompressed) file if there is one." % (len(low), len(content)))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
