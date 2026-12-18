"""Extracts a PDF for the knowledge-import skill: page text, page images and contact sheets.

Usage: python pdf_extract.py file.pdf out_dir [first_page_number]
Writes out_dir/pages.md (text per page), out_dir/pages/p<NN>.png (one image per page) and
out_dir/sheet_<k>.png (16 labelled thumbnails each, to map the document quickly), and
out_dir/images.json, the manifest the quality check uses to prove every picture was read:
{ "file", "pages", "hidden": [], "images": [ { "id": "p<NN>.png", "slide": <page>, "path", "status": "content",
"pictures": <count> } ] }: one entry per page holding pictures (screenshots, diagrams, photos),
rendered at twice the resolution so small text stays legible.
"figures": [ { "id": "p<NN>_<k>.png", "slide", "path", "width", "height" } ]: each picture of at least
120x80 pt cropped from the page render into out_dir/figures/, ready to be inserted in an element's
rich text (![alt](img:<id>), SKILL.md step 4). A drawing made of vector shapes has no picture object:
crop it with crop_figure.py.
first_page_number numbers the pages of a split file as in the whole document (e.g. 38).
Works without Poppler: pypdfium2 bundles its own PDF engine.
"""
import json
import os
import sys

import pypdfium2 as pdfium
import pypdfium2.raw as pdfium_c
from PIL import Image, ImageDraw


def crop_pictures(rendered, boxes, page_height, n, fig_dir, min_w=120, min_h=80):
    """Crops each picture (PDF points, origin bottom left) from the page render, biggest first;
    a picture inside one already cropped is skipped."""
    scale = rendered.height / page_height
    kept, out = [], []
    for left, bottom, right, top in sorted(boxes, key=lambda b: -(b[2] - b[0]) * (b[3] - b[1])):
        if right - left < min_w or top - bottom < min_h:
            continue
        if any(left >= k[0] - 2 and right <= k[2] + 2 and bottom >= k[1] - 2 and top <= k[3] + 2 for k in kept):
            continue
        kept.append((left, bottom, right, top))
        box = (max(0, int(left * scale)), max(0, int((page_height - top) * scale)),
               min(rendered.width, int(right * scale)), min(rendered.height, int((page_height - bottom) * scale)))
        fid = "p%02d_%d.png" % (n, len(kept))
        path = os.path.join(fig_dir, fid)
        rendered.crop(box).save(path)
        out.append({"id": fid, "slide": n, "path": path, "width": box[2] - box[0], "height": box[3] - box[1]})
    return out


def main(src, out, first=1):
    page_dir = os.path.abspath(os.path.join(out, "pages"))
    fig_dir = os.path.abspath(os.path.join(out, "figures"))
    os.makedirs(page_dir, exist_ok=True)
    os.makedirs(fig_dir, exist_ok=True)
    figures = []
    pdf = pdfium.PdfDocument(src)
    lines, images, chars, manifest = ["# " + os.path.basename(src), ""], [], 0, []
    for i, page in enumerate(pdf):
        n = first + i
        text = page.get_textpage().get_text_range().strip()
        chars += len(text)
        lines += ["## Page %d" % n, text, ""]
        boxes = [obj.get_bounds() for obj in page.get_objects(filter=[pdfium_c.FPDF_PAGEOBJ_IMAGE], max_depth=5)]
        pictures = len(boxes)
        path = os.path.join(page_dir, "p%02d.png" % n)
        rendered = page.render(scale=2.0 if pictures else 1.0).to_pil()
        rendered.save(path)
        figures += crop_pictures(rendered, boxes, page.get_height(), n, fig_dir)
        images.append((n, path))
        if pictures:
            lines.insert(len(lines) - 1, "[image: %s] (%d picture(s) on this page: read the page image)" % (path, pictures))
            manifest.append({"id": os.path.basename(path), "slide": n, "path": path, "status": "content", "pictures": pictures})
    with open(os.path.join(out, "pages.md"), "w") as f:
        f.write("\n".join(lines))
    with open(os.path.join(out, "images.json"), "w") as f:
        json.dump({"file": os.path.basename(src), "pages": len(pdf), "hidden": [], "images": manifest, "figures": figures}, f, indent=1)

    w, h, cols = 480, 270, 4
    for k in range(0, len(images), 16):
        chunk = images[k:k + 16]
        rows = (len(chunk) + cols - 1) // cols
        sheet = Image.new("RGB", (w * cols, h * rows), "white")
        draw = ImageDraw.Draw(sheet)
        for j, (n, path) in enumerate(chunk):
            x, y = (j % cols) * w, (j // cols) * h
            sheet.paste(Image.open(path).convert("RGB").resize((w, h)), (x, y))
            draw.rectangle([x, y, x + 60, y + 22], fill="black")
            draw.text((x + 4, y + 4), "p%d" % n, fill="yellow")
        sheet.save(os.path.join(out, "sheet_%d.png" % (k // 16 + 1)))

    # Little text per page means the pages are images: read them visually.
    print("%d pages, %d text characters%s" % (
        len(pdf), chars, " (image-only: read the page images)" if chars < 100 * len(pdf) else ""))
    print("Pages with pictures to read: %s" % (", ".join(str(m["slide"]) for m in manifest) or "none"))
    print("Figures cropped (insertable): %d" % len(figures))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2], int(sys.argv[3]) if len(sys.argv) > 3 else 1)
