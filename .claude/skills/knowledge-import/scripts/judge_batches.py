"""Builds the LLM-as-a-judge batches of a knowledge-import payload (SKILL.md step 5).

Usage: python judge_batches.py payload.json --images images.json --out dir [--size 8] [--only 3,7,12]

Each item gets its 1-based `index`, its fields and `comment`, plus what the judge must look at:
- `images`: every picture of the pages or slides it cites (from the extractor's images.json:
  content, repeated and unreadable entries), as { "id", "path", "status" };
- `hiddenPages`: the cited slides that are hidden in the deck (possibly outdated);
- `insertedPictures`: the figures its description or customer content inserts (![alt](img:<id>)),
  as { "id", "path", "alt" }, to check each one matches its alt text and its place.
Writes dir/batch<k>.json (up to --size items each) and prints how many images each batch carries.
--only judges a subset (the fix-and-re-judge pass).
"""
import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # run with -I: the sibling script isn't on the path
from quality_check import PICTURE, cited_pages  # noqa: E402
from images import figures  # noqa: E402

FIELDS = ("elementName", "typicalQuestions", "description", "customerContent", "summary", "sourceLocation",
          "customerFacing", "contexts", "comment")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("payload")
    ap.add_argument("--images", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--size", type=int, default=8)
    ap.add_argument("--only", default="")
    a = ap.parse_args()
    with open(a.payload) as f:
        items = json.load(f)["items"]
    with open(a.images) as f:
        man = json.load(f)
    hidden = set(man.get("hidden") or [])
    figs = figures(man)
    by_page = {}
    for im in man["images"]:
        if im["status"] != "icon":
            by_page.setdefault(im["slide"], []).append({"id": im["id"], "path": im["path"], "status": im["status"]})
    only = {int(x) for x in a.only.split(",") if x.strip()}
    rows = []
    for i, it in enumerate(items, 1):
        if only and i not in only:
            continue
        pages = cited_pages(it.get("sourceLocation"))
        row = {"index": i}
        row.update({k: it.get(k) for k in FIELDS if it.get(k) not in (None, "", [], {})})
        row["images"] = [im for p in sorted(pages) for im in by_page.get(p, [])]
        row["hiddenPages"] = sorted(pages & hidden)
        pics = [(alt, src[4:]) for k in ("description", "customerContent") for alt, src in PICTURE.findall(it.get(k) or "")
                if src.startswith("img:")]
        if pics:
            row["insertedPictures"] = [{"id": fid, "path": (figs.get(fid) or {}).get("path"), "alt": alt} for alt, fid in pics]
        rows.append(row)
    os.makedirs(a.out, exist_ok=True)
    for b in range(0, len(rows), a.size):
        chunk = rows[b:b + a.size]
        path = os.path.join(a.out, "batch%d.json" % (b // a.size + 1))
        with open(path, "w") as f:
            json.dump(chunk, f, ensure_ascii=False, indent=1)
        print("%s: items %s, %d images" % (path, ",".join(str(r["index"]) for r in chunk), sum(len(r["images"]) for r in chunk)))


if __name__ == "__main__":
    main()
