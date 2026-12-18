---
name: knowledge-import
description: Digest a PDF, PPTX, HTML or image file (text, images and diagrams) into Knowledge articles to be (internal knowledge and/or customer facing content) and save them in Salesforce as a Knowledge_Import__c record with Knowledge_Import_Item__c children and the file attached, ready for review, Check for Existing Knowledge Articles and Create Draft Article. Use when the user asks to import, digest, ingest or extract knowledge from a document into the org.
---

# Knowledge import

Turns one file into reviewed Knowledge_Import_Item__c records, one per Knowledge article to be: Claude reads the text **and** looks at the images and diagrams, then writes every article in the same shape.

Salesforce side (this project): objects `Knowledge_Import__c` / `Knowledge_Import_Item__c` / `Knowledge_Import_Context__c`, Apex REST `KnowledgeImportRest` at `/services/apexrest/knowledgeimport/v1`. The running user needs the **Knowledge_Import_Admin** permission set. After the import, users review the elements in Salesforce, run **Check for Existing Knowledge Articles** on the import, then **Create Draft Article** on each element.

## 1. File and org
- Get the file path. Supported: `.pdf`, `.pptx`, `.html`/`.htm`, `.png`/`.jpg`/`.jpeg`/`.webp`/`.gif`. For `.docx`/`.ppt`/`.key`, ask the user to export to PDF first.
- Target org: the project's target-org (`sf config get target-org --json`) unless the user names one. Say which org you will write to; it is confirmed again in step 6.
- Fetch the **context catalogue** of that org (the values articles are tagged with):
  ```bash
  sf api request rest /services/apexrest/knowledgeimport/v1 --method GET --target-org <alias>
  ```
  It returns `contexts`: the 5 context types in order (Country, Channel, Customer, Product, Brand), each with its `definition` and its active `values` (`code`, `name`, `definition`). Keep it for step 4. A type with no value can't be used; if no type has values, say so and skip contexts.

## 2. Ask which contents to generate
Use AskUserQuestion with **one multiSelect question** (never two: a second question forces an answer). Two options, because the two contents go into two different fields:
- "Internal knowledge": articles for the company's users (facts, advisor how-tos, back-office procedures, tools, escalation rules), saved in **Description**;
- "Customer facing content": the version a customer may be told or sent (policies, delivery, payment, returns, FAQ), written for the client, saved in **Customer Facing Content**.

If nothing is picked, ask again. Keep which contents were asked for: internal, customer, or both. Never put the two contents in the same field (see `references/knowledge.md`). Optionally ask for a language if the user wants output in a language other than the document's.

## 3. Read the whole document, images included
Work in the scratchpad; never write into the user's folders.
**Every picture is content until you have looked at it.** Screenshots, forms, matrices and diagrams often hold what the text doesn't (menu paths, field and button labels, statuses, deadlines, reason codes, addresses). The extractors write `images.json`, the list of pictures to read; the quality check (step 5) refuses to pass while one of them on a cited page was not reviewed.
- **Use the original file.** If the user gives a "compressed" copy, or the extractor warns that the images look compressed, ask for the original: compressed screenshots can't be read.
- **PDF**: Read the file with `pages` in blocks of 20 (`1-20`, `21-40`, ...) until the end. Look at every chart, diagram, table and photo: describe what it shows and the relationships (flows, arrows, hierarchies, numbers), not just its caption.
  If Read can't render PDF pages ("pdftoppm is not installed"), use the extractor instead (no Poppler needed):
  ```bash
  python3 -m venv "$SCRATCH/ki-venv" && "$SCRATCH/ki-venv/bin/pip" -q install pypdfium2 pillow
  "$SCRATCH/ki-venv/bin/python" -I "<this skill dir>/scripts/pdf_extract.py" "<file.pdf>" "$SCRATCH/ki-out" [first_page_number]
  ```
  Read `pages.md`, then the `sheet_*.png` contact sheets to map the document, then **every** `pages/pNN.png` listed in `images.json` (the pages holding pictures, rendered at double resolution). If it reports **image-only**, the text is empty: read every page image. For a file split from a larger document, pass the first page number (e.g. `38`) so sources match the whole document.
- **PPTX**: run the extractor, then Read `slides.md` and **every** `[image: ...]` it lists (all the `content` and `repeated` entries of `images.json`):
  ```bash
  python3 -m venv "$SCRATCH/ki-venv" && "$SCRATCH/ki-venv/bin/pip" -q install python-pptx pillow
  "$SCRATCH/ki-venv/bin/python" -I "<this skill dir>/scripts/pptx_extract.py" "<file.pptx>" "$SCRATCH/ki-out"
  ```
  - Text comes in reading order (top to bottom, left to right), tables row by row, charts as their values, SmartArt as its text; diagrams drawn with native shapes come through as their text only: say so in the preview if a slide relies on them.
  - Pictures shown smaller than 120x80 px (icons) and the same picture on 3+ slides (logos, pictograms; listed once) are sorted out for you. An `[image not readable]` line (WMF/EMF) needs the slide exported as a picture: ask the user, or say in the preview what can't be read.
  - Slides hidden in the deck are marked **`(HIDDEN: possibly outdated)`**: extract them like the others, but a hidden slide never overrides a visible one, and the quality check flags every element citing one as possibly outdated (`Outdated` issue), for the content owner to confirm.
- **HTML**: Read the file; ignore navigation, scripts and styles; Read local images it references (`<img src>` relative to the file). Do not fetch remote URLs unless the user asks.
- **Image**: Read it directly.

Note for each element where it came from (`p. 4-5`, `slide 7`, `section "Returns"`).

## 4. Extract
Follow `references/knowledge.md`. Rules for every element:
- Knowledge only: facts and information, and the users' procedures and how-tos. A sample conversation, a role-play script or a sales pitch to rehearse is not an article (the rules it teaches are).
- **One complete article per topic**, facts and advisor steps together, per-market differences inside it (see `references/knowledge.md`). Before the quality check, list the topics with their pages and merge any two that cover the same pages.
- Write in the document's language (or the language the user chose).
- `typicalQuestions`: a list of 3 to 5; `summary`: at most 2 sentences.
- **Contents, per the step 2 answer:** internal knowledge in `description`, customer facing content in `customerContent`, each only if it was asked for, and never mixed: no internal step, tool, account, team or escalation path in `customerContent`; no copy of the customer version in `description`.
- `description` (and `customerContent`) complete enough to be used without the file, including what the images/diagrams add: for a screenshot, the screen, the path to it, the fields, buttons and statuses it shows; for a form or a matrix, its fields or columns and their values; for a flowchart, each branch.
- Never copy personal data or credentials from the document, text or images (client or employee names, emails, phones, private addresses, order, tracking or claim numbers, logins, passwords, tokens, account IDs): write "the shared carrier account", "the client's order number". Tell the user in the preview which pages hold credentials (they should be removed from the source and rotated) or customer data.
- Write `description`, `customerContent` and `summary` in **Markdown**, structured as `references/knowledge.md` shows. They are stored in Rich Text fields, so keep to what the Lightning rich text editor renders and edits cleanly:
  - short paragraphs separated by a blank line;
  - **bold** for labels and key terms (`**Conditions:** ...`), *italic* sparingly;
  - a section title as a line of its own starting with `## ` (it becomes a bold paragraph: the editor has no heading style);
  - `- ` bullet lists and `1. ` numbered lists, **one level only** (an indented line under an item is kept with that item);
  - links as `[text](https://...)`;
  - no tables (write one bullet per row: `- FR: 14 days, label included`), no code blocks, no HTML;
  - pictures only as `![alt text](img:<figure id>)` (below).
- **Key pictures:** insert a figure when it shows what text alone explains badly: the screen where a step happens, a form to fill, a flowchart, a matrix, a diagram. Not logos, icons, photos or decorative images.
  - Figures are the `figures` of `images.json`: for a PDF, each picture cropped from its page (`figures/pNN_k.png`); for a PPTX, the slide pictures (`images/slideN_k.*`). A drawing made of shapes, or a part of a page, needs a crop: `"$SCRATCH/ki-venv/bin/python" -I "<this skill dir>/scripts/crop_figure.py" "$SCRATCH/ki-out/images.json" "<page or slide image>" p12_flow --slide 12 --box 0.05,0.2,0.95,0.7`. Look at every figure you insert.
  - Put `![alt](img:<id>)` on its own line right after the paragraph or step it illustrates (indented under a list item to stay with it). At most about 3 per element, each from a page the element cites.
  - The alt text says what the picture shows ("Order screen: the Refund button is top right"): prompts and screen readers only get that. The text must stay complete without the picture.
  - **Personal data or credentials on a picture** (names, emails, phones, order, tracking or claim numbers, logins): cover them with `crop_figure.py ... --mask x0,y0,x1,y1` (repeat per region; the figure is marked masked), or leave the picture out. Never insert one unmasked.
  - Internal screenshots go in `description` only; a picture goes in `customerContent` only when a client may see it.
- Never invent facts that are not in the document; leave a field empty rather than guess.

## 5. Quality check (always, before the preview)
1. Write the payload (Markdown, not yet converted) to `$SCRATCH/ki-payload.json` in the format of step 7.
2. **Judge every element with a different prompt (LLM as a judge):** write the batches, with each item's pictures and hidden slides:
   ```bash
   "$SCRATCH/ki-venv/bin/python" -I "<this skill dir>/scripts/judge_batches.py" "$SCRATCH/ki-payload.json" --images "$SCRATCH/ki-out/images.json" --out "$SCRATCH/ki-judge"
   ```
   Then launch separate subagents (Agent tool, general-purpose) with the prompt in `references/judge.md`, one batch file each, filled with the file path and how to read it (the PDF, the extracted page images or `slides.md`). Run up to 4 subagents in parallel. Never judge in your own context: the judge must not have seen the extraction. Collect their JSON answers into one list in `$SCRATCH/ki-judge.json`. The judge works in two steps:
   - **Complete:** it reads every picture of the element's pages, then adds to the description every fact its pages and pictures give that is missing (`completedDescription`, with `added` saying what it added), and accounts for each picture in `imagesChecked`.
   - **Highlight:** it lists what remains as issues: `Contradiction` (pages that disagree), `Wrong` (an unsupported statement or a format breach it could not correct), `Ambiguous` (pages unclear or open to two readings), `Missing` (a detail the pages don't give).
3. **Fix and re-judge:** for each element with a `Wrong` issue or a score of 1-2, or with pictures the check lists as **not reviewed**, correct it from its pages, then judge those elements once more with a new subagent (`judge_batches.py ... --only 3,7,12`). Keep the second answer. Don't loop further, except for pictures still not reviewed: those are never left unreviewed. A `Contradiction` or `Ambiguous` issue is in the source, not in the extraction: don't fix it, it is shown to the user and kept in Quality Notes.
4. **Coverage, counts and status:**
   ```bash
   python3 -I "<this skill dir>/scripts/quality_check.py" "$SCRATCH/ki-payload.json" --pages <N> [--first <first page number>] \
     --skip "1:cover,2:table of contents,6:decorative image only" \
     --images "$SCRATCH/ki-out/images.json" --judge "$SCRATCH/ki-judge.json"
   ```
   - **Images:** every picture on a cited page must be in a judge's `imagesChecked`; the others are listed as **not reviewed** (status Warnings): re-judge their elements (step 3). Unreadable pictures and pictures on skipped pages are listed: open the latter yourself and extract them if they hold facts ("image only" is a skip reason only for a decorative picture). Never run the check without `--images`: it then can't pass.
   - **Hidden slides:** each element citing one gets an `Outdated` issue (Minor issues): it shows in Quality Notes and on the Quality Alert flag.
   - Every page or slide must be cited in an element's `sourceLocation`, unless it is **only a decorative image**, a cover, divider, table of contents or unfinished placeholder, or holds no knowledge at all (e.g. a role-play script). Procedures and how-tos are internal knowledge: never skip them. List the skipped pages with `--skip` and an honest reason.
   - A page with knowledge that is not cited is a miss: extract it, or say why in the preview.
   - **Overlapping articles:** two items that share half or more of their cited pages are listed (and make the status Warnings). Merge them into one topic article and re-run the check, unless they really answer unrelated questions: then say why in the preview.
   - The script replaces each completed description, computes each verdict (Fail for a Contradiction or Wrong issue or a score of 1-2; Minor issues for an Ambiguous, Missing or Outdated issue or a score of 3; else Pass), writes the findings into the item's notes (they replace its `comment`, which the judge reported on), and puts the counts, the coverage, the completions, the issues and the status (Passed, Warnings, Failed) into `payload.quality`.

## 6. Preview and confirm
Start with the quality summary the script printed (status, element count, pages not referenced, images reviewed, hidden slides, judge results), and the pages holding credentials or customer data. Then show a table: #, Element name, Summary, Questions (count), Pictures (count; list the masked ones and give the figure paths so the user can open them), Verdict (with the issues when not Pass, and "completed" when the check added facts), Contents (Internal, Customer or both, as asked in step 2), Contexts (e.g. `Country: FR, UK · Channel: Online`; blank = all), Source. List separately any context value the document uses that is not in the catalogue (e.g. a new country), as values the admin may create in the Knowledge Import Contexts tab: they are not sent. Tell the user anything you could not read. Let them drop, rename or edit rows. Then ask for an explicit yes to write **N items to org <alias>** (this creates records). No yes, no write.

## 7. Save to Salesforce
1. The payload in `$SCRATCH/ki-payload.json` (from step 5, with any edits the user asked for):
   ```json
   { "fileName": "guide.pdf",
     "items": [ { "elementName": "...", "typicalQuestions": ["...", "...", "..."],
                  "description": "<internal knowledge>", "customerContent": "<customer facing content>",
                  "summary": "...", "sourceLocation": "p. 4",
                  "contexts": { "Country": ["FR", "UK"], "Channel": ["ONLINE"] } } ] }
   ```
   `quality` (written by `quality_check.py`): `{ "status", "review", "pageCount" }` on the body and `{ "verdict", "completeness", "accuracy", "notes" }` on each item; they fill the Quality fields of the Knowledge Import and its elements. `notes` is Markdown grouped by kind of issue (converted to rich text in step 2) and `headline` a one-line count ("1 contradiction, 2 ambiguities"). An element judged Minor issues or Fail shows a red **Quality Alert** flag, and its Comment starts with a one-line alert ("Quality check (Fail): 1 contradiction, 2 ambiguities. See Quality Notes."): the findings themselves are only in Quality Notes.
   `description`: the internal knowledge (left out when only customer facing content was asked for). `customerContent`: the customer facing content, saved in Customer Facing Content (left out when only internal knowledge was asked for); the endpoint ticks Customer Facing when it is given.
   `comment` (optional, before the quality check): what you noticed while extracting, e.g. a contradiction in the source ("slide 20 says Monday to Friday, its notes Monday to Saturday"). The judge receives it and reports it as an issue; the script then drops it, so the finding ends up in Quality Notes, with the flag and a one-line alert in Comment. Never leave such notes inside a customer-facing article.
   `contexts`: codes from the catalogue, keyed by context type; leave a type out when the element applies to all its values. An unknown code is a 400 that lists the allowed codes: fix it and resend.
   Items are created with Status New; the endpoint stores the questions one per line (at most 10; a `typicalQuestion` string is also accepted). `type`, if sent, must be Knowledge.
2. Convert the Markdown of `description`, `customerContent`, `summary` and `quality.notes` to rich-text HTML (in place), then take the pictures out of the payload into `ki-patches.json` (they are too large for the import call):
   ```bash
   python3 -I "<this skill dir>/scripts/md_to_html.py" "$SCRATCH/ki-payload.json"
   "$SCRATCH/ki-venv/bin/python" -I "<this skill dir>/scripts/images.py" prepare "$SCRATCH/ki-payload.json" "$SCRATCH/ki-out/images.json" --out "$SCRATCH/ki-patches.json"
   ```
3. Create the records, saving the answer:
   ```bash
   sf api request rest /services/apexrest/knowledgeimport/v1 --method POST --body @"$SCRATCH/ki-payload.json" --target-org <alias> > "$SCRATCH/ki-response.json"
   ```
   Returns `{ importId, itemIds }`. A 400 says which item is wrong: fix it and resend (nothing was saved). A 403 means the user lacks Knowledge_Import_Admin.
   Then add the pictures, one update per element (Salesforce stores each `data:` image as its own rich text image, with the record; Create Draft Article copies them onto the article):
   ```bash
   "$SCRATCH/ki-venv/bin/python" -I "<this skill dir>/scripts/images.py" apply "$SCRATCH/ki-patches.json" "$SCRATCH/ki-response.json" --target-org <alias>
   ```
   It prints, per element, how many images Salesforce stored. A failed element keeps its text without pictures: say so in the report.
4. Attach the file to the import (Files related list):
   ```bash
   python3 -I "<this skill dir>/scripts/content_version_body.py" "<file>" <importId> "$SCRATCH/ki-file.json"
   sf api request rest /services/data/v67.0/sobjects/ContentVersion --method POST --body @"$SCRATCH/ki-file.json" --target-org <alias>
   ```
   Files above ~35 MB can't go through this JSON call: tell the user to attach the file manually on the record.
5. Report: the record link (`sf org open --target-org <alias> --path /lightning/r/Knowledge_Import__c/<importId>/view --url-only`), the number of items, the pictures stored, and whether the file was attached. Remind the user of the next steps in Salesforce: review the elements, run **Check for Existing Knowledge Articles** on the import, then **Create Draft Article** on each element worth publishing.
