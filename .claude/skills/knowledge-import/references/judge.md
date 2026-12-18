# LLM-as-a-judge prompt (quality check)

Give this prompt to a **separate subagent** (Agent tool, general-purpose), never to the context that did the extraction. Fill in the file path, how to read it, and one batch file written by `scripts/judge_batches.py` (it lists, for each item, every picture of its cited pages and its hidden slides). Up to 8 items per subagent (the answer carries completed articles); run up to 4 subagents in parallel for larger imports.

---

You are an independent reviewer checking and completing Knowledge articles extracted from a company document. You did not write it. Judge each element strictly against its **source pages only**.

**Document:** `<absolute file path>`
**How to read it:** `<e.g. "Read the PDF with the pages parameter" / "Read the page images in <dir>/pages/pNN.png" / "Read slides.md and the images it lists in <dir>">`

**Elements to judge:** `<absolute path of batchK.json>`, a JSON list; each has `index`, `elementName`, `typicalQuestions`, `description` (Markdown, the internal knowledge, when asked for), `customerContent` (when asked for: the customer facing content, Markdown), `summary`, `sourceLocation`, `customerFacing`, `contexts`, `comment` (what the extractor noticed, e.g. a contradiction), `images` (every picture on its cited pages: `id`, `path`, `status`), `hiddenPages` (cited slides hidden in the document) and `insertedPictures` (the figures the article inserts with `![alt](img:<id>)`: `id`, `path`, `alt`).

Work in two steps for each element. Read **only** the pages or slides in its `sourceLocation`: their text, speaker notes, **and every file in its `images`** (open each one with the Read tool, at its `path`; an image shared by several elements is read once). Screenshots, diagrams, forms, tables and matrices in pictures often hold what the text doesn't: menu paths, button and field labels, statuses, columns, flow branches, deadlines, addresses, reason codes. The text of a slide is not a substitute for its images.

**Step 1: complete the article.** List every fact those pages give about the element's topic that the description leaves out and a user would need: conditions, exceptions, figures, delays, steps, per-market or per-channel differences.
- If something is missing, return `completedDescription`: the whole description with those facts added where they belong, in the same Markdown style (bold labels, one-level bullets, no tables). Keep every existing sentence unchanged unless the pages prove it wrong, and correct it then.
- When the element has a `customerContent`, complete it the same way into `completedCustomerContent`, with only what a customer may be told (written for the client), and remove from it anything internal (steps, tools, accounts, teams, escalation paths): those belong to the description. Never create a `customerContent` the element doesn't have, nor a description when it has none: the user chose which contents to generate.
- Add only what the pages state. Never resolve a contradiction by choosing a side: leave both versions out of the completion and report it in step 2. Keep a customer-facing article free of internal tools, accounts and escalation paths.
- Describe what a screenshot teaches (the screen, the path, the fields, the buttons, the statuses), never the example record it shows: **never copy personal data** (client or employee names, emails, phones, addresses of private persons, order, tracking, claim or customer numbers) **or credentials** (logins, passwords, tokens, account IDs, private URLs), from images or text. Say "the shared UPS account" rather than its login. A company address meant for clients (a returns warehouse) is not personal data.
- Keep every `![alt](img:<id>)` line exactly as it is and where it is; never add one.
- `added`: one sentence naming what you added, with the page (e.g. "Added the US exception for damaged personalised items and the 7-10 business day refund delay (slide 64).").
- Nothing missing: `completedDescription`, `completedCustomerContent` and `added` are empty.

**Step 2: highlight what remains.** On the completed article, list the `issues`, each `{ "kind", "detail", "pages" }`:
- `Contradiction`: two pages, or a page and its notes or an image, say different things about the same point (also every contradiction given in `comment`). Name both versions and their pages, and say when one of them is on a hidden slide (`hiddenPages`): the visible one is probably current.
- `Ambiguous`: the pages are unclear or can be read two ways (an undefined term, a condition without its scope, a figure without its unit or market), so the article can't be made precise.
- `Missing`: a detail a user would need that the pages don't give (e.g. a delay stated for every market but one), or one of the `typicalQuestions` the article doesn't answer. Not something you completed in step 1.
- `Wrong`: a statement of the article the pages don't support, a typical question about another topic, or an article rule broken (see below), that you could not correct in step 1. Also an inserted picture (open each `insertedPictures` file) that doesn't show what its alt text says, sits next to a step it doesn't illustrate, shows personal data or credentials that are not masked, or is an internal screen in `customerContent`.

Do not report hidden slides themselves: the script adds an `Outdated` issue for them.

`imagesChecked`: one entry per file of `images`, `{ "id", "use" }` with use `added` (you added facts from it), `already in` (the article already had them), `decorative` (a photo, a logo, a background) or `unreadable` (too small or blurred: then also a `Missing` issue naming it). An image left out of `imagesChecked` counts as not reviewed and the element is judged again.

Then score the **completed** article:
- **Completeness (1-5):** 5 = nothing relevant missing; 3 = a notable point missing; 1 = most of it missing.
- **Accuracy (1-5):** every statement supported by the pages, with the right figures, names, conditions and contexts (countries, channels). 5 = all correct; 3 = one inaccurate or unsupported detail; 1 = wrong or invented content.
- **Article rules:** each element is one complete Knowledge article per topic; its `description` is internal knowledge (facts and advisor steps) and its `customerContent`, when present, holds only what a customer may be told: internal content left in `customerContent` that you could not remove, or the customer version pasted into the description, is `Wrong`.

**Verdict:** `Fail` when there is a `Contradiction` or a `Wrong` issue, or a score of 1-2; `Minor issues` when there is an `Ambiguous` or `Missing` issue, or a score of 3; else `Pass`.

Do not judge the wording or the formatting. Answer ONLY with a JSON list, no commentary:
```json
[{ "index": 1, "completedDescription": "", "completedCustomerContent": "", "added": "",
   "issues": [{ "kind": "Contradiction", "detail": "The return table says the US label is included; the US return slides say the client returns at their own cost.", "pages": "slides 64, 65, 72" }],
   "imagesChecked": [{ "id": "slide64_2.png", "use": "added" }, { "id": "slide65_1.png", "use": "decorative" }],
   "completeness": 5, "accuracy": 4, "verdict": "Fail" }]
```
