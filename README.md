# hackaton-ki — Knowledge Import, inside Salesforce

> Hackathon goal: reproduce the Claude Code skill's result — 38 articles from a 126-slide deck, with quality scores and pictures — without a laptop. 100% inside Salesforce.

## The problem

Today a laptop does half the work:

| Laptop (Claude Code skill) | Salesforce (already built) |
|---|---|
| Extract text and pictures | Review the items |
| Write one article per topic | Check for duplicates |
| Judge the quality | Create a draft article |
| Preview and approve | A person publishes |
| REST call into Salesforce → | |

**Goal: replace the laptop row. Keep the Salesforce row as it is.**

## The baseline

[knowledge-articles.md](knowledge-articles.md) — 38 articles generated from the *Online Orders Process Book* (126 slides) by the Claude Code skill. This is the quality bar every track must match:

- **38 articles**, one per topic, with typical questions, structured description and source location
- **Quality scores:** 25 Pass / 13 Minor issues / 1 Fail (source contradiction)
- **0 images not reviewed**, 20 pictures embedded in 5 articles
- **All 126 slides covered** (13 skipped: covers, dividers, empty placeholders)

## Three tracks

### Track B — Agentforce Vibes (test first)
A browser-based VS Code launched from Salesforce Setup, running on the Claude Agent SDK — the same engine as Claude Code. **Our skill may run as is.**

The skill is in `.claude/skills/knowledge-import/`. Six things to verify:
- **V1** The skill is discovered
- **V2** Python and libraries run (`python-pptx`, `pillow`, `pypdfium2`)
- **V3** A file can be uploaded
- **V4** It can read pictures
- **V5** Judges run as sub-agents
- **V6** It can call the org's REST API

### Track A — Fully native (build in parallel)
Apex + Prompt Builder + Data 360. A button for business users. Most robust, most to build.

Pipeline: Upload → Extract → Outline → Write → Judge → Save

Starter assets in `force-app/`:
- **Prompt Templates:** `KI_PDFExtraction`, `KI_ImageExtraction`, `KI_ImproveImageDesc`, `KI_OptimizeContent`
- **LWC:** `kiProcessingProgress` (real-time item filmstrip), `kiRunAllStepper` (step + timer), `kiContentSelection` (multi-file selector)
- **Apex + objects:** already deployed on the hackathon org (`hackaton-dgk`)

Three HIGH risks to watch: pictures through the Models API (needs a file-input prompt template), PPTX not a supported type (cut into PDF slices), Data 360 chunks may not keep slide numbers.

### Track C — Hybrid (fallback)
Python scripts run locally or on a cloud VM. Extract + crop pictures + coverage check on the VM; Prompts + judge + review app on Salesforce. Only needed if A and B hit size limits.

## Org

Alias: `hackaton-dgk`  
The review app (objects, Apex, LWC, permset) is already deployed. Connect with:
```bash
sf org login web --instance-url https://trailsignup-d8420ea33c1918.my.salesforce.com --alias hackaton-dgk
```

## Repo structure

```
.claude/skills/knowledge-import/   # The Claude Code skill (Track B)
  SKILL.md                         # Skill instructions
  references/knowledge.md          # Article format spec
  references/judge.md              # Judge prompt
  scripts/                         # pptx_extract, pdf_extract, quality_check...

force-app/main/default/
  classes/                         # KnowledgeImportRest, KnowledgeImportArticle...
  lwc/                             # kiProcessingProgress, kiRunAllStepper, kiContentSelection...
  genAiPromptTemplates/            # KI_PDFExtraction, KI_ImageExtraction...
  objects/                         # Knowledge_Import__c, Knowledge_Import_Item__c...

knowledge-articles.md              # Baseline: 38 articles from the 126-slide deck
```
