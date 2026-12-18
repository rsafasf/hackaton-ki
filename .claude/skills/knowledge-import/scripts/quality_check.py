"""Quality check of a knowledge-import payload, run before the preview (SKILL.md step 5).

Usage:
  python quality_check.py payload.json --pages N [--first 1] [--skip "1:cover,6:image only,2:table of contents"]
                          --images images.json [--judge judge.json]

- Coverage: every page from --first to --first+N-1 must be cited in an item's sourceLocation
  ("p. 4-5", "Slides 19, 57", "slide 7", "pages 10-16, 33"), unless --skip gives it a reason
  (image only, cover, divider, table of contents, outside the requested contents).
- Counts: items per type.
- Overlaps: two Knowledge items sharing half or more of their cited pages (the smaller set) are
  listed: one topic should be one article (references/types.md).
- Images: images.json is the extractor's manifest. Every picture of a cited page must appear in the
  judge's `imagesChecked` of an item citing that page; the others are listed as not reviewed (re-judge
  those items). Unreadable pictures, and pictures on skipped pages, are listed too. Without a manifest
  the images are not verified and the status can't be Passed.
- Hidden slides: an item citing a slide hidden in the deck gets an `Outdated` issue (possibly outdated
  content, to confirm with the content owner): Minor issues at least.
- Judge: judge.json is the LLM-as-a-judge result (references/judge.md), a list of
  { "index": <1-based item number>, "completedDescription": "...", "completedCustomerContent": "...", "added": "...",
    "issues": [{ "kind": "Contradiction"|"Ambiguous"|"Missing"|"Wrong", "detail": "...", "pages": "..." }],
    "imagesChecked": [{ "id": "slide12_2.png", "use": "added"|"already in"|"decorative"|"unreadable" }],
    "completeness": 1-5, "accuracy": 1-5 }.
  Step 1: a non-empty completedDescription replaces the item's description (the missing facts added),
  and a non-empty completedCustomerContent its customerContent (only when the item has one).
  Step 2: the verdict is computed from the issues and scores: Fail for a Contradiction or Wrong issue
  or a score of 1-2, Minor issues for an Ambiguous, Missing or Outdated issue or a score of 3, else Pass.
  The notes (Markdown, one bold title per kind of issue, one bullet per finding with its pages, then
  what was completed) go to Quality Notes; a one-line headline ("1 contradiction, 2 ambiguities") goes
  to the Comment alert. They replace the extractor's comment (the judge received it and reports its
  contradictions as issues).
- Inserted pictures: each ![alt](img:<id>) in a description or customer content must be a figure of
  images.json (Failed otherwise), come from a page the element cites, and have alt text (Warnings
  otherwise); an external image (![..](https://..)) is a warning (it is dropped). Masked figures are listed.
- Status: Failed when an item is Fail or inserts an unknown figure; Warnings when an item has minor issues, an item was not
  judged, Knowledge items overlap, a page is neither cited nor skipped, a picture was not reviewed
  or is unreadable, or there is no image manifest; else Passed.

Writes payload["quality"] = { status, review (rich-text HTML), pageCount } and prints the summary.
"""
import argparse
import html
import json
import os
import re
import sys
from collections import Counter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # run with -I: the sibling script isn't on the path
from images import figures  # noqa: E402

PICTURE = re.compile(r"!\[([^\]]*)\]\(([^)\s]+)\)")

PAGE_REF = re.compile(r"(?i)\b(?:p|pp|page|pages|slide|slides)\.?\s*([\d\s,\-–and&]+)")


def cited_pages(location):
    pages = set()
    for m in PAGE_REF.finditer(location or ""):
        for part in re.split(r"[,&]|\band\b", m.group(1)):
            part = part.strip()
            r = re.match(r"^(\d+)\s*[-–]\s*(\d+)$", part)
            if r:
                a, b = int(r.group(1)), int(r.group(2))
                pages.update(range(min(a, b), max(a, b) + 1))
            elif part.isdigit():
                pages.add(int(part))
    return pages


def ranges(numbers):
    out, nums = [], sorted(numbers)
    i = 0
    while i < len(nums):
        j = i
        while j + 1 < len(nums) and nums[j + 1] == nums[j] + 1:
            j += 1
        out.append(str(nums[i]) if i == j else "%d-%d" % (nums[i], nums[j]))
        i = j + 1
    return ", ".join(out)


KIND_TITLES = [("Contradiction", "Contradictions", "contradiction", "contradictions"),
               ("Wrong", "Wrong statements", "wrong statement", "wrong statements"),
               ("Ambiguous", "Ambiguities", "ambiguity", "ambiguities"),
               ("Missing", "Missing details", "missing detail", "missing details"),
               ("Outdated", "Possibly outdated", "possibly outdated source", "possibly outdated sources")]


def notes_markdown(issues, added):
    """Quality Notes in Markdown (md_to_html turns it into rich text): one bold title per kind of
    issue, one bullet per finding with its pages, then what the check completed."""
    blocks = []
    for kind, title, _, _ in KIND_TITLES + [(k, k, k, k) for k in sorted({x["kind"] for x in issues} - {t[0] for t in KIND_TITLES})]:
        found = [x for x in issues if x["kind"] == kind]
        if found:
            blocks.append("**%s**\n\n%s" % (title, "\n".join(
                "- %s%s" % ("*%s:* " % x["pages"].strip() if (x.get("pages") or "").strip() else "", x["detail"].strip()) for x in found)))
    if added:
        blocks.append("**Completed by the check**\n\n- " + added)
    return "\n\n".join(blocks)


def headline(issues):
    """One line for the Comment alert, e.g. '1 contradiction, 2 ambiguities'."""
    c = Counter(x["kind"] for x in issues)
    parts = ["%d %s" % (c[k], one if c[k] == 1 else many) for k, _, one, many in KIND_TITLES if c[k]]
    return ", ".join(parts)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("payload")
    ap.add_argument("--pages", type=int, required=True)
    ap.add_argument("--first", type=int, default=1)
    ap.add_argument("--skip", default="")
    ap.add_argument("--judge")
    ap.add_argument("--images")
    a = ap.parse_args()

    with open(a.payload) as f:
        payload = json.load(f)
    items = payload.get("items", [])
    all_pages = set(range(a.first, a.first + a.pages))
    skipped = {}
    for entry in filter(None, (x.strip() for x in a.skip.split(","))):
        num, _, reason = entry.partition(":")
        for p in cited_pages("p. " + num.strip()):
            skipped[p] = reason.strip() or "no content"
    cited = set()
    for it in items:
        cited |= cited_pages(it.get("sourceLocation"))
    cited &= all_pages
    missing = sorted(all_pages - cited - set(skipped))

    judged = {}
    if a.judge:
        with open(a.judge) as f:
            for r in json.load(f):
                judged[int(r["index"])] = r
    overlaps = []
    know = [(i, cited_pages(it.get("sourceLocation"))) for i, it in enumerate(items, 1) if (it.get("type") or "Knowledge") == "Knowledge"]
    for x in range(len(know)):
        for y in range(x + 1, len(know)):
            (i, a_p), (k, b_p) = know[x], know[y]
            if a_p and b_p and len(a_p & b_p) * 2 >= min(len(a_p), len(b_p)):
                overlaps.append((i, k, a_p & b_p))

    manifest = {"hidden": [], "images": []}
    if a.images:
        with open(a.images) as f:
            manifest = json.load(f)
    hidden = set(manifest.get("hidden") or [])
    to_read = [im for im in manifest["images"] if im["status"] in ("content", "repeated")]
    checked = {}
    for r in judged.values():
        for c in r.get("imagesChecked") or []:
            if isinstance(c, dict) and c.get("id"):
                checked[c["id"]] = (c.get("use") or "").strip().lower()
            elif isinstance(c, str):
                checked[c] = "checked"
    cited_by_items = set()
    for it in items:
        cited_by_items |= cited_pages(it.get("sourceLocation"))
    not_reviewed = [im for im in to_read if im["slide"] in cited_by_items and im["id"] not in checked]
    unreadable = [im for im in manifest["images"] if im["status"] == "unreadable" or checked.get(im["id"]) == "unreadable"]
    on_skipped = [im for im in to_read if im["slide"] in skipped]
    images_added = sum(1 for v in checked.values() if v == "added")

    completed, kinds = [], Counter()
    for i, it in enumerate(items, 1):
        r = judged.get(i)
        old = sorted(cited_pages(it.get("sourceLocation")) & hidden)
        if old and r is not None:
            r["issues"] = [x for x in (r.get("issues") or []) if (x.get("kind") or "").strip().lower() != "outdated"]
            r["issues"].append({
                "kind": "Outdated", "pages": ("slides " if len(old) > 1 else "slide ") + ranges(old),
                "detail": "Cites slides hidden in the document, possibly outdated: confirm with the content owner that they still apply."})
        if not r:
            continue
        if (r.get("completedDescription") or "").strip():
            it["description"] = r["completedDescription"].strip()
            completed.append(i)
        if (r.get("completedCustomerContent") or "").strip() and (it.get("customerContent") or "").strip():
            it["customerContent"] = r["completedCustomerContent"].strip()
            if i not in completed:
                completed.append(i)
        issues = [x for x in (r.get("issues") or []) if (x.get("detail") or "").strip()]
        for x in issues:
            x["kind"] = (x.get("kind") or "Missing").strip().capitalize()
            kinds[x["kind"]] += 1
        found = {x["kind"] for x in issues}
        scores = [int(r.get(k) or 5) for k in ("completeness", "accuracy")]
        r["verdict"] = ("Fail" if found & {"Contradiction", "Wrong"} or min(scores) <= 2
                        else "Minor issues" if found & {"Ambiguous", "Missing", "Outdated"} or min(scores) == 3 else "Pass")
        lines = ["%s%s: %s" % (x["kind"], " (%s)" % x["pages"].strip() if (x.get("pages") or "").strip() else "", x["detail"].strip())
                 for x in issues]
        if i in completed and (r.get("added") or "").strip():
            lines.append("Completed by the check: " + r["added"].strip())
        r["notes"] = "\n".join(lines)  # one finding per line, for the review and the console
        r["issueList"] = issues
        added = r.get("added", "").strip() if i in completed else ""
        it["quality"] = {k: r.get(k) for k in ("verdict", "completeness", "accuracy")}
        it["quality"]["notes"] = notes_markdown(issues, added)
        it["quality"]["headline"] = headline(issues)
        it.pop("comment", None)

    figs = figures(manifest)
    pic_unknown, pic_page, pic_alt, pic_external, pic_count, masked = [], [], [], [], Counter(), set()
    for i, it in enumerate(items, 1):
        pages = cited_pages(it.get("sourceLocation"))
        for key in ("description", "customerContent"):
            for alt, src in PICTURE.findall(it.get(key) or ""):
                if not src.startswith("img:"):
                    pic_external.append("#%d %s" % (i, src))
                    continue
                fid = src[4:]
                pic_count[i] += 1
                fig = figs.get(fid)
                if not fig:
                    pic_unknown.append("#%d %s" % (i, fid))
                    continue
                if fig.get("slide") not in pages:
                    pic_page.append("#%d %s (page %s)" % (i, fid, fig.get("slide")))
                if not alt.strip():
                    pic_alt.append("#%d %s" % (i, fid))
                if fig.get("masked"):
                    masked.add(fid)
    pic_warn = pic_page or pic_alt or pic_external

    verdicts = Counter((judged[i].get("verdict") or "Not judged") if i in judged else "Not judged" for i in range(1, len(items) + 1))
    failed = [i for i, r in judged.items() if r.get("verdict") == "Fail"]
    flagged = sorted(i for i, r in judged.items() if r.get("verdict") in ("Fail", "Minor issues"))
    status = "Failed" if failed or pic_unknown else "Warnings" if (missing or overlaps or verdicts.get("Minor issues") or verdicts.get("Not judged")
                                                   or not_reviewed or unreadable or not a.images or pic_warn) else "Passed"

    e = lambda s: html.escape(str(s), quote=False)
    types = Counter(it.get("type") or "Knowledge" for it in items)
    parts = ["<p><strong>Result:</strong> %s</p>" % status,
             "<p><strong>Elements:</strong> %d</p><ul>%s</ul>" % (len(items), "".join("<li>%s: %d</li>" % (e(t), n) for t, n in sorted(types.items())))]
    cov = "<p><strong>Page coverage:</strong> %d of %d pages cited" % (len(cited), len(all_pages))
    if skipped:
        cov += ", %d without content to extract" % len(skipped)
    cov += ".</p>"
    if missing:
        cov += "<p><strong>Pages not referenced:</strong> %s</p>" % e(ranges(missing))
    if skipped:
        by_reason = {}
        for p, r in skipped.items():
            by_reason.setdefault(r, []).append(p)
        cov += "<ul>%s</ul>" % "".join("<li>%s: pages %s</li>" % (e(r), e(ranges(ps))) for r, ps in sorted(by_reason.items()))
    parts.append(cov)
    if a.images:
        img = "<p><strong>Images:</strong> %d to read on cited pages, %d reviewed by the check, %d added facts</p>" % (
            sum(1 for im in to_read if im["slide"] in cited_by_items), sum(1 for im in to_read if im["id"] in checked), images_added)
        if not_reviewed:
            img += "<p><strong>Images not reviewed:</strong> %s</p>" % e(", ".join(im["id"] for im in not_reviewed))
        if unreadable:
            img += "<p><strong>Images not readable:</strong> %s</p>" % e(", ".join(im["id"] for im in unreadable))
        if on_skipped:
            img += "<p><strong>Images on skipped pages</strong> (check they hold nothing to extract): %s</p>" % e(", ".join(im["id"] for im in on_skipped))
        if hidden:
            img += "<p><strong>Hidden slides</strong> (possibly outdated): %s</p>" % e(ranges(hidden))
        parts.append(img)
    else:
        parts.append("<p><strong>Images:</strong> not verified (no image manifest).</p>")
    if pic_count or pic_external:
        pic = "<p><strong>Pictures inserted:</strong> %d in %d element(s)</p>" % (sum(pic_count.values()), len(pic_count))
        for label, found in (("Pictures not found", pic_unknown), ("Pictures from pages the element doesn't cite", pic_page),
                             ("Pictures without alt text", pic_alt), ("External images (dropped)", pic_external),
                             ("Masked pictures", sorted(masked))):
            if found:
                pic += "<p><strong>%s:</strong> %s</p>" % (label, e(", ".join(found)))
        parts.append(pic)
    if overlaps:
        parts.append("<p><strong>Overlapping articles</strong> (one topic should be one article):</p><ul>%s</ul>" % "".join(
            "<li>%s / %s: pages %s</li>" % (e(items[i - 1].get("elementName")), e(items[k - 1].get("elementName")), e(ranges(p)))
            for i, k, p in overlaps))
    parts.append("<p><strong>Judge (completeness and accuracy):</strong> %s</p>" % e(", ".join("%s %d" % (k, v) for k, v in sorted(verdicts.items()))))
    parts.append("<p><strong>Completed by the check:</strong> %d element(s)</p>" % len(completed))
    if kinds:
        parts.append("<p><strong>Issues:</strong> %s</p>" % e(", ".join("%s %d" % (k, v) for k, v in sorted(kinds.items()))))
    if flagged:
        parts.append("<ol>%s</ol>" % "".join(
            "<li><strong>%s</strong> (%s, completeness %s/5, accuracy %s/5)<ul>%s</ul></li>" % (
                e(items[i - 1].get("elementName")), e(judged[i].get("verdict")), judged[i].get("completeness"),
                judged[i].get("accuracy"), "".join("<li>%s</li>" % e(l) for l in judged[i]["notes"].split("\n") if l))
            for i in flagged))
    payload["quality"] = {"status": status, "review": "".join(parts), "pageCount": a.pages}
    with open(a.payload, "w") as f:
        json.dump(payload, f, ensure_ascii=False, indent=1)

    print("Status: %s" % status)
    print("Elements: %d (%s)" % (len(items), ", ".join("%s %d" % (t, n) for t, n in sorted(types.items()))))
    print("Pages cited: %d/%d; not referenced: %s; skipped: %s" % (len(cited), len(all_pages), ranges(missing) or "none",
                                                                    ranges(skipped) or "none"))
    if a.images:
        print("Images: %d not reviewed%s; %d unreadable; %d on skipped pages; hidden slides: %s" % (
            len(not_reviewed), (" (" + ", ".join(im["id"] for im in not_reviewed) + ")") if not_reviewed else "",
            len(unreadable), len(on_skipped), ranges(hidden) or "none"))
    else:
        print("Images: NOT VERIFIED (pass --images images.json)")
    print("Pictures inserted: %d in %d element(s)%s" % (sum(pic_count.values()), len(pic_count),
          "".join("; %s: %s" % (label, ", ".join(found)) for label, found in (
              ("NOT FOUND", pic_unknown), ("page not cited", pic_page), ("no alt text", pic_alt),
              ("external, dropped", pic_external), ("masked", sorted(masked))) if found)))
    print("Overlapping articles: %s" % ("; ".join("#%d/#%d (%s)" % (i, k, ranges(p)) for i, k, p in overlaps) or "none"))
    print("Judge: %s" % ", ".join("%s %d" % (k, v) for k, v in sorted(verdicts.items())))
    print("Completed by the check: %s" % (", ".join("#%d" % i for i in completed) or "none"))
    print("Issues: %s" % (", ".join("%s %d" % (k, v) for k, v in sorted(kinds.items())) or "none"))
    for i in flagged:
        print("  #%d %s: %s (C%s A%s)" % (i, items[i - 1].get("elementName"), judged[i].get("verdict"),
                                         judged[i].get("completeness"), judged[i].get("accuracy")))
        for l in judged[i]["notes"].split("\n"):
            print("      " + l)


if __name__ == "__main__":
    main()
