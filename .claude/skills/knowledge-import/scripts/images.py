"""Puts the figures inserted in the elements into Salesforce rich text (SKILL.md step 7).

Salesforce stores an <img src="data:image/...;base64,..."> saved through the API as its own rich
text image (servlet/rtaImage), kept with the record and shown to whoever can see it; Create Draft
Article copies such images onto the article. The pictures are too large for the single import call
(Apex heap), so they go in one update per element, after the records are created.

Usage:
  python images.py prepare payload.json images.json --out patches.json
      After md_to_html.py. Takes every <img src="img:<figure id>"> out of the payload (the import call
      creates the elements without them) and writes patches.json: per element index, the full
      Description__c / Customer_Facing_Content__c HTML with each figure embedded (at most 1400 px wide,
      PNG, or JPEG when the PNG is over 600 KB; displayed at most 700 px wide).
  python images.py apply patches.json response.json --target-org <alias>
      response.json is the import call's answer ({ importId, itemIds }). Updates each element with its
      pictures, then reads it back and prints how many images Salesforce stored.
"""
import argparse
import base64
import html
import io
import json
import os
import re
import subprocess
import sys

FIELDS = {"description": "Description__c", "customerContent": "Customer_Facing_Content__c"}
IMG = re.compile(r'<img src="img:([A-Za-z0-9_.\-]+)" alt="([^"]*)">')
MAX_WIDTH, SHOWN_WIDTH, PNG_LIMIT = 1400, 700, 600 * 1024


def figures(manifest):
    """Insertable figures by id: the "figures" list, plus the readable content pictures and pages."""
    out = {}
    for im in manifest.get("images") or []:
        if im.get("path") and im.get("status") in ("content", "repeated"):
            out[im["id"]] = im
    for fig in manifest.get("figures") or []:
        out[fig["id"]] = fig
    return out


def data_uri(path):
    from PIL import Image
    im = Image.open(path)
    if im.mode in ("RGBA", "LA", "P"):
        im = im.convert("RGBA")
        bg = Image.new("RGB", im.size, "white")
        bg.paste(im, mask=im.split()[-1])
        im = bg
    else:
        im = im.convert("RGB")
    if im.width > MAX_WIDTH:
        im = im.resize((MAX_WIDTH, round(im.height * MAX_WIDTH / im.width)), Image.LANCZOS)
    buf = io.BytesIO()
    im.save(buf, "PNG", optimize=True)
    kind = "png"
    if buf.tell() > PNG_LIMIT:
        buf = io.BytesIO()
        im.save(buf, "JPEG", quality=85)
        kind = "jpeg"
    return "data:image/%s;base64,%s" % (kind, base64.b64encode(buf.getvalue()).decode("ascii")), im.width


def strip(value):
    """The HTML without its figures (and without the paragraphs or line breaks they leave empty)."""
    t = re.sub(r"(<br>)?" + IMG.pattern, "", value)
    return re.sub(r"<p>\s*</p>", "", t)


def prepare(a):
    with open(a.payload) as f:
        payload = json.load(f)
    with open(a.images) as f:
        figs = figures(json.load(f))
    patches, unknown, count, cache = {}, [], 0, {}
    for i, it in enumerate(payload.get("items", []), 1):
        for key, field in FIELDS.items():
            value = it.get(key) or ""
            if value and not value.lstrip().startswith("<") and "](img:" in value:
                sys.exit("Item %d %s is still Markdown: run md_to_html.py first." % (i, key))
            found = IMG.findall(value)
            if not found:
                continue

            def embed(m):
                fid = m.group(1)
                if fid not in figs:
                    unknown.append("#%d %s" % (i, fid))
                    return ""
                if fid not in cache:
                    cache[fid] = data_uri(figs[fid]["path"])
                uri, width = cache[fid]
                return '<img src="%s" alt="%s" width="%d">' % (uri, m.group(2), min(width, SHOWN_WIDTH))

            full = IMG.sub(embed, value)
            patches.setdefault(str(i), {})[field] = full
            it[key] = strip(value)
            count += len(found)
    if unknown:
        sys.exit("Unknown figures (fix the img: references, run quality_check.py): " + ", ".join(unknown))
    with open(a.payload, "w") as f:
        json.dump(payload, f, ensure_ascii=False, indent=1)
    with open(a.out, "w") as f:
        json.dump(patches, f)
    for idx, p in patches.items():
        size = sum(len(v) for v in p.values())
        if size > 5 * 1024 * 1024:
            print("WARNING: item %s carries %.1f MB of pictures: drop or crop some." % (idx, size / 1048576.0))
    print("%d picture(s) in %d element(s), %d distinct figure(s); payload stripped, %s written" % (
        count, len(patches), len(cache), a.out))


def sf(args):
    r = subprocess.run(["sf"] + args, capture_output=True, text=True)
    if r.returncode != 0:
        raise RuntimeError((r.stderr or r.stdout).strip()[-500:])
    return r.stdout


def apply(a):
    with open(a.patches) as f:
        patches = json.load(f)
    with open(a.response) as f:
        ids = json.load(f)["itemIds"]
    base = "/services/data/v67.0/sobjects/Knowledge_Import_Item__c/"
    tmp = os.path.join(os.path.dirname(os.path.abspath(a.patches)), "image-patch.json")
    failed = 0
    for idx, fields in sorted(patches.items(), key=lambda x: int(x[0])):
        item = ids[int(idx) - 1]
        with open(tmp, "w") as f:
            json.dump(fields, f)
        try:
            sf(["api", "request", "rest", base + item, "--method", "PATCH", "--body", "@" + tmp, "--target-org", a.target_org])
            back = json.loads(sf(["api", "request", "rest", base + item + "?fields=" + ",".join(fields), "--target-org", a.target_org]))
            stored = sum(html.unescape(back.get(f) or "").count("/servlet/rtaImage") for f in fields)
            wanted = sum(v.count("<img ") for v in fields.values())
            print("#%s %s: %d/%d image(s) stored" % (idx, item, stored, wanted))
            failed += stored < wanted
        except RuntimeError as e:
            print("#%s %s: FAILED %s" % (idx, item, e))
            failed += 1
    os.remove(tmp)
    print("Done: %d element(s) updated, %d with a problem" % (len(patches) - failed, failed))
    sys.exit(1 if failed else 0)


def main():
    ap = argparse.ArgumentParser()
    sub = ap.add_subparsers(dest="cmd", required=True)
    p = sub.add_parser("prepare")
    p.add_argument("payload")
    p.add_argument("images")
    p.add_argument("--out", required=True)
    q = sub.add_parser("apply")
    q.add_argument("patches")
    q.add_argument("response")
    q.add_argument("--target-org", required=True)
    a = ap.parse_args()
    prepare(a) if a.cmd == "prepare" else apply(a)


if __name__ == "__main__":
    main()
