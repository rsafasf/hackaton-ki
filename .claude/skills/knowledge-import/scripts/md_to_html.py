"""Converts the Markdown of a knowledge-import payload to rich-text HTML for Salesforce.

Usage: python md_to_html.py payload.json   (rewrites the file in place)

The item fields `description`, `customerContent`, `summary` and `quality.notes` are written in Markdown by the skill and stored in
Rich Text Area fields. Only HTML the Lightning rich text editor shows and edits cleanly is
produced: <p>, <br>, <strong>, <em>, <a>, <img>, and single-level <ul>/<ol> with <li>. Headings become
bold paragraphs (the editor has no heading style), nested list items are flattened to one level,
and table rows become list items. A value that already starts with an HTML tag is left as is.
A picture from the document, `![alt](img:<figure id>)`, becomes `<img src="img:<id>" alt="...">`:
images.py embeds the figure later (SKILL.md step 7). Other image sources stay text (no external images).
"""
import html
import json
import re
import sys

FIELDS = ("description", "customerContent", "summary")


IMAGE = re.compile(r"!\[([^\]]*)\]\(([^)\s]+)\)")


def inline(text):
    pics = []

    def keep(m):
        alt = re.sub(r"[*_`]", "", m.group(1)).strip()
        if not m.group(2).startswith("img:"):
            return alt  # no external images: the alt text stays
        pics.append('<img src="%s" alt="%s">' % (html.escape(m.group(2)), html.escape(alt)))
        return "\x00%d\x00" % (len(pics) - 1)

    t = html.escape(IMAGE.sub(keep, text), quote=False)
    t = re.sub(r"`([^`]+)`", r"\1", t)
    t = re.sub(r"\[([^\]]+)\]\((https?://[^)\s]+)\)", r'<a href="\2" target="_blank">\1</a>', t)
    t = re.sub(r"\*\*(.+?)\*\*|__(.+?)__", lambda m: "<strong>%s</strong>" % (m.group(1) or m.group(2)), t)
    t = re.sub(r"(?<![\w*])\*(?!\s)(.+?)(?<!\s)\*(?!\w)|(?<![\w_])_(?!\s)(.+?)(?<!\s)_(?![\w_])",
               lambda m: "<em>%s</em>" % (m.group(1) or m.group(2)), t)
    return re.sub(r"\x00(\d+)\x00", lambda m: pics[int(m.group(1))], t)


BULLET = re.compile(r"^\s*[-*+•]\s+(.*)$")
NUMBER = re.compile(r"^\s*\d+[.)]\s+(.*)$")
HEADING = re.compile(r"^\s{0,3}#{1,6}\s+(.*?)\s*#*\s*$")
TABLE_RULE = re.compile(r"^\s*\|?\s*:?-{2,}")


def to_html(md):
    if md is None:
        return None
    text = str(md).strip()
    if not text or text.startswith("<"):
        return text or None
    out, para, items, kind = [], [], [], None

    def flush_para():
        if para:
            out.append("<p>%s</p>" % "<br>".join(inline(l.strip()) for l in para))
            para.clear()

    def flush_list():
        nonlocal kind
        if items:
            out.append("<%s>%s</%s>" % (kind, "".join("<li>%s</li>" % "<br>".join(inline(x) for x in i.split("\n")) for i in items), kind))
            items.clear()
        kind = None

    for line in text.replace("\r\n", "\n").split("\n"):
        if not line.strip():
            flush_para()
            flush_list()
            continue
        if TABLE_RULE.match(line):
            continue
        h = HEADING.match(line)
        b = BULLET.match(line)
        n = NUMBER.match(line)
        if h:
            flush_para()
            flush_list()
            out.append("<p><strong>%s</strong></p>" % inline(h.group(1)))
        elif line.strip().startswith("|"):
            cells = [c.strip() for c in line.strip().strip("|").split("|")]
            flush_para()
            if kind not in (None, "ul"):
                flush_list()
            kind = "ul"
            items.append(" · ".join(c for c in cells if c))
        elif b or n:
            flush_para()
            want = "ul" if b else "ol"
            # An indented item under another item stays with it (one list level only).
            if items and line.startswith((" ", "\t")):
                items[-1] += "\n" + ("• " if b else "") + (b or n).group(1).strip()
                continue
            if kind and kind != want:
                flush_list()
            kind = kind or want
            items.append((b or n).group(1).strip())
        else:
            if items and line.startswith(("  ", "\t")):
                items[-1] += ("\n" if IMAGE.match(line.strip()) else " ") + line.strip()
                continue
            flush_list()
            para.append(line)
    flush_para()
    flush_list()
    return "".join(out)


def main(path):
    with open(path) as f:
        payload = json.load(f)
    for item in payload.get("items", []):
        for field in FIELDS:
            if item.get(field):
                item[field] = to_html(item[field])
        q = item.get("quality")
        if isinstance(q, dict) and q.get("notes"):
            q["notes"] = to_html(q["notes"])
    with open(path, "w") as f:
        json.dump(payload, f, ensure_ascii=False, indent=1)
    print("%d items converted" % len(payload.get("items", [])))


if __name__ == "__main__":
    main(sys.argv[1])
