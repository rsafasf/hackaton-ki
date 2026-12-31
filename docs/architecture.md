# Architecture — Knowledge Import

This document describes every component in the repo: what it does, its inputs, its outputs, and how it connects to the rest.

---

## Overview

```
                    ┌─────────────────────────────────────────────┐
                    │              Salesforce org                  │
                    │                                              │
  PDF / PPTX        │  ┌──────────┐    ┌──────────────────────┐  │
  ──────────────►   │  │  Upload  │───►│  Knowledge_Import__c │  │
                    │  │  button  │    │  (import job)        │  │
                    │  └──────────┘    └──────────┬───────────┘  │
                    │                             │               │
                    │              ┌──────────────▼────────────┐  │
                    │              │  LWC kiImportOrchestrator │  │
                    │              │  (to build — Track A)     │  │
                    │              └──────────────┬────────────┘  │
                    │                             │               │
                    │         ┌───────────────────▼────────────┐  │
                    │         │  Prompt Templates               │  │
                    │         │  KI_PDFExtraction               │  │
                    │         │  KI_ImageExtraction             │  │
                    │         │  KI_OptimizeContent             │  │
                    │         └───────────────────┬────────────┘  │
                    │                             │               │
                    │         ┌───────────────────▼────────────┐  │
                    │         │  REST endpoint                  │  │
                    │         │  /apexrest/knowledgeimport/v1   │  │
                    │         └───────────────────┬────────────┘  │
                    │                             │               │
                    │  ┌──────────────────────────▼────────────┐  │
                    │  │  Knowledge_Import_Item__c (38 items)  │  │
                    │  │  Review · Check duplicates · Publish  │  │
                    │  └───────────────────────────────────────┘  │
                    └─────────────────────────────────────────────┘
```

---

## Salesforce objects

### `Knowledge_Import__c`
The import job. One record per document (or batch of documents).

| Field | Type | Description |
|---|---|---|
| `File_Name__c` | Text | Name of the source file |
| `Import_Date__c` | DateTime | When the import was created |
| `Item_Count__c` | Number | Number of items created |
| `Page_Count__c` | Number | Number of pages/slides in the source |
| `Quality_Status__c` | Picklist | Passed / Warnings / Failed |
| `Quality_Review__c` | Long Text | Quality summary (coverage, scores) |

Related list: `Knowledge_Import_Item__c`

### `Knowledge_Import_Item__c`
One record per Knowledge article to be created. Master-detail on `Knowledge_Import__c`.

| Field | Type | Description |
|---|---|---|
| `Element_Name__c` | Text | Article title |
| `Summary__c` | Text (1000) | 1-2 sentence summary |
| `Description__c` | Rich Text | Internal knowledge (advisor how-tos, facts) |
| `Customer_Facing_Content__c` | Rich Text | Customer-facing version |
| `Typical_Question__c` | Long Text | One question per line (up to 10) |
| `Source_Location__c` | Text | e.g. "slides 11-17" |
| `Status__c` | Picklist | New / Processed |
| `Quality_Verdict__c` | Picklist | Pass / Minor issues / Fail |
| `Quality_Notes__c` | Rich Text | Issues found by the judge |
| `Quality_Flag__c` | Checkbox | True when verdict is not Pass |
| `Completeness_Score__c` | Number | 1-5 |
| `Accuracy_Score__c` | Number | 1-5 |
| `Context_1__c` → `Context_5__c` | Text | Country, Channel, Customer, Product, Brand |
| `Article_Id__c` | Text | Filled after Create Draft Article |

### `Knowledge_Import_Context__c`
Catalogue of context values (Country, Channel, etc.) shown when tagging items. Managed in the **Knowledge Import Contexts** tab.

### `Knowledge_Import_Setup__mdt`
Custom metadata. Stores the field mapping used by **Create Draft Article** — which item field fills which Knowledge article field.

---

## Apex classes

### `KnowledgeImportRest`
**REST endpoint** at `/services/apexrest/knowledgeimport/v1`.

- `GET` — returns the context catalogue (all active `Knowledge_Import_Context__c` records, grouped by type).
- `POST` — receives the JSON payload `{ fileName, items[] }`, creates one `Knowledge_Import__c` and N `Knowledge_Import_Item__c`, converts Markdown to rich-text HTML, stores inline images. Returns `{ importId, itemIds[] }`.

Payload shape:
```json
{
  "fileName": "guide.pdf",
  "items": [{
    "elementName": "Return Policy",
    "typicalQuestions": ["How long do I have to return?", "..."],
    "summary": "Returns accepted within 30 days.",
    "description": "## Facts\n...",
    "sourceLocation": "slides 64-66",
    "contexts": { "Country": ["FR"], "Channel": ["ONLINE"] }
  }]
}
```

### `KnowledgeImportArticle`
Called by the **Create Draft Article** quick action. Reads the field mapping from `Knowledge_Import_Setup__mdt`, creates a draft `Knowledge__kav`, copies rich-text content and inline images, marks the item Processed.

### `KnowledgeImportCheck`
Called by the **Check for Existing Knowledge Articles** quick action. Uses the Prompt Template `Knowledge_Import_Duplicate_Check` (Einstein Prompt Builder) to compare New items against published Knowledge articles and flag duplicates.

### `KnowledgeImportContexts`
Trigger + handler. Keeps `Context_1__c` → `Context_5__c` on `Knowledge_Import_Item__c` in sync when context values are renamed or deactivated.

### `KnowledgeImportUtil`
Shared utilities: Markdown-to-HTML conversion, rich-text image embedding (data: URI → Salesforce rtaImage), string truncation.

### `KnowledgeImportSetup`
Called by the **Knowledge Import Setup** LWC. Reads and writes the `Knowledge_Import_Setup__mdt` field mapping, and returns the list of fields on the target Knowledge article object (found at runtime).

---

## LWC components

### `kiCreateArticle`
Quick action on `Knowledge_Import_Item__c`. Calls `KnowledgeImportArticle`, shows a spinner, then opens the created draft article. Already on the item record page.

### `kiKnowledgeCheck`
Quick action on `Knowledge_Import__c`. Calls `KnowledgeImportCheck` (Prompt Template). Shows results inline.

### `kiArticleSetup`
The **Knowledge Import Setup** tab. Lets admins configure which item field maps to which Knowledge field, and choose the record type and language for created articles.

### `kiItemContexts`
Displays and edits the 5 context fields on an item record. Shows available values from the catalogue with their definitions.

### `kiContextRecalc`
Quick action to recalculate context fields on all items of an import (useful after adding new context values).

### `kiUtils`
Shared JS utilities (label resolution, date formatting).

---

## LWC components — imported from EDF, adapted (Track A starters)

These three components come from the EDF Canopée knowledge optimizer. They are adapted (renamed `ki*`, EDF references removed) but **not yet wired** to the import pipeline. They are the UI building blocks for the orchestrator LWC to build.

### `kiProcessingProgress`
Real-time item filmstrip. Receives an array of `{ name, status, confidence }` items and renders chips with status badges (Queued / Processing / Done / Failed), a completion ring, and a Retry button for failed items. Emits `retry` and `reviewitem` events. **No Apex call** — purely presentational.

### `kiRunAllStepper`
Step progress bar with a live elapsed timer. Receives `stages` (array of step labels), `activeTitle`, `activeDetail`, `pipelineState`, `startTimestamp`. Renders connected step nodes with a detail card and animated progress bar. **No Apex call** — purely presentational.

### `kiContentSelection`
Multi-file selector. Receives `images` and `pdfs` arrays, renders a filterable checklist with thumbnails (lazy-loaded via IntersectionObserver), tristate select-all, and IMAGE/PDF tabs. Emits `confirm ({ selectedImageIds, selectedPdfIds })` and `cancel`. **No Apex call** — purely presentational.

---

## Prompt Templates

All four are adapted from EDF Canopée (`EDF_Knowledge*` → `KI_*`). They use a file input (ContentDocument) so the LLM receives the actual file — no text extraction needed from Apex.

### `KI_PDFExtraction`
**Input:** `File` (ContentDocument — a PDF), `orgUrl`.  
**Output:** `{ html, confidence, warnings }` — structured HTML of the full document, one `<div>` per page, with inline descriptions of every picture.  
Covers 6 content types (flowcharts, tables, diagrams, org charts, general text, other) with specific rules per type.

### `KI_ImageExtraction`
**Input:** `File` (ContentDocument — an image), `orgUrl`.  
**Output:** `{ html, confidence, warnings }` — HTML description of a single image. Used for pictures that need a separate extraction pass.

### `KI_ImproveImageDesc`
**Input:** `File` (the image), `orgUrl`, `currentExtraction` (existing HTML), `improvementRequest` (free text feedback).  
**Output:** updated HTML. Human-in-the-loop refinement — the LLM sees the image AND the current extraction and applies only the requested changes.

### `KI_OptimizeContent`
**Input:** `articleContentToOptimize` (HTML string with `Field: <apiName> content` markers).  
**Output:** one `<div id="Content_<apiName>">` per field — tables converted to `<ul>` lists, decorative markup stripped, optimised for RAG indexing. Used as a post-processing step after article creation.

---

## Claude Code skill

**Path:** `.claude/skills/knowledge-import/`

The skill that runs today on a laptop (Track B: may run inside Agentforce Vibes without changes).

| File | Description |
|---|---|
| `SKILL.md` | Full skill instructions — 7-step pipeline from file to Salesforce |
| `references/knowledge.md` | Article format spec: structure, granularity rules, Markdown conventions |
| `references/judge.md` | Judge prompt — given to a separate subagent to check and complete each article |
| `scripts/pptx_extract.py` | Extracts text and images from a PPTX into `slides.md` + `images/` |
| `scripts/pdf_extract.py` | Extracts text and page images from a PDF (requires `pypdfium2`) |
| `scripts/judge_batches.py` | Splits items into batches of 8 for parallel judge subagents |
| `scripts/quality_check.py` | Coverage check: pages cited, images reviewed, overlapping articles, verdicts |
| `scripts/md_to_html.py` | Converts Markdown fields to rich-text HTML before the REST call |
| `scripts/images.py` | Extracts inline images from the payload and patches them onto records after creation |
| `scripts/crop_figure.py` | Crops a figure from a page image, optionally masking personal data regions |
| `scripts/content_version_body.py` | Builds the JSON body to attach the source file to the import record |

**Pipeline summary (7 steps):**
1. Get the file path and fetch the context catalogue from the org
2. Ask the user which contents to generate (internal / customer-facing)
3. Read the whole document, text and every picture
4. Extract one article per topic following `references/knowledge.md`
5. Quality check: judge subagents complete and score each article, `quality_check.py` verifies coverage
6. Preview the results and ask for explicit approval
7. Convert Markdown to HTML, POST to `/apexrest/knowledgeimport/v1`, attach the source file

---

## Quick actions

| Action | Object | What it does |
|---|---|---|
| Create Draft Article | `Knowledge_Import_Item__c` | Creates a draft `Knowledge__kav` from the item using the Setup mapping |
| Check Knowledge | `Knowledge_Import__c` | Runs duplicate check via Prompt Template against published articles |
| Recalculate Contexts | `Knowledge_Import__c` | Recalculates context fields on all items |

---

## Org: hackaton-dgk

Everything in `force-app/` is already deployed on the hackathon org.

Connect:
```bash
sf org login web \
  --instance-url https://trailsignup-d8420ea33c1918.my.salesforce.com \
  --alias hackaton-dgk
```

Assign the permission set:
```bash
sf org assign permset --name Knowledge_Import_Admin --target-org hackaton-dgk
```

Open the app:
```bash
sf org open --target-org hackaton-dgk --path /lightning/n/Knowledge_Import__c
```
