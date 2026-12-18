# Knowledge article format

Fields of every element: `elementName`, `typicalQuestions`, `summary`, `description` and/or `customerContent`, `sourceLocation`, `contexts`.

`description`, `customerContent` and `summary` are written in Markdown (converted to rich text before saving; see SKILL.md step 4 for the allowed formatting). Every article follows the structure below, so all of them read the same way.

Everything a user needs to know to do their work, written as knowledge articles. A Knowledge element carries up to **two separate contents**, each in its own field, generated only when the user asked for it (SKILL.md step 2):
- **Internal knowledge** (`description`, field Description): for the company's users: the facts **and** the advisor how-tos ("how to reset a client's password in SFCC"), back-office procedures, tool workarounds, escalation rules, request classifications, sales and conversation guidance.
- **Customer facing content** (`customerContent`, field Customer Facing Content): what can be told or sent to a customer: return policy, accepted payment types, gift services, loyalty points, delivery options, FAQ answers, brand history, CSR (RSE) policy, store locations and opening hours, product details. Written for the client.

The two never share a field: internal steps, tools, accounts, team names, escalation paths and back-office files never go in `customerContent`, and the customer version is never pasted into `description`. When both are asked for, one element holds both (the same topic, two audiences). When only one is asked for, leave the other field out:
- internal knowledge only: no `customerContent`;
- customer facing content only: no `description`; a topic with nothing a customer may be told (a pure back-office procedure) is not extracted.

A procedure written for users (a back-office process, a tool how-to, an escalation path) is internal knowledge: it is extracted like the facts, never left out.

**Granularity: one complete article per topic.** A topic is the subject a client or an advisor asks about ("Returns", "Parcel tracking", "Promo codes", "Order cancellation").
- The article holds everything the document says about the topic: the facts a client may be told, conditions, exceptions, per-market differences, and the advisor steps. Gather them from every page that treats the topic, even pages far apart.
- Never two articles on the same topic, and never a "facts" article plus a "how to" article from the same pages: they are one article with two sections.
- Per-market or per-channel differences go in a `**By market:**` section of one article, not one article per country; its `contexts` list every value it covers.
- Split a topic only when its parts answer unrelated questions, or when one article would go over about 700 words. An article under about 80 words is merged into its nearest topic.

- **elementName**: the topic as an article title ("Returns: windows, labels and addresses", "Promo codes").
- **typicalQuestions**: 3 to 5 questions the article answers: how a customer would ask, how an advisor would ask, and a market or channel variant where one exists ("Can I return a gift?", "A client wants to return an order: what do I do?", "How long do I have to return in the US?"). No near-duplicates, and none the article doesn't answer.
- **description** (internal knowledge): the full answer with conditions, exceptions, figures and what tables, screenshots or diagrams show, and the steps for advisors. Insert the key screenshot or diagram of a step right after it (`![alt](img:<id>)`, SKILL.md step 4); the text still says everything the picture shows.
- **customerContent** (customer facing content): the same topic answered for the client: what applies to them, conditions, exceptions, delays, fees and per-market differences, in plain words ("You can return your order within 30 days"). Only what a customer may be told.
- **summary**: the answer to the main question in 1-2 sentences, safe to read to a client when customer content is generated.
- Not an article: a sample conversation or a role-play script; the training material around it (what to say, the rules) is.
- **description format** (internal knowledge):
  1. A first paragraph with the answer.
  2. `## Facts`: the facts, with `**Conditions:**`, `**Exceptions:**` or `**By market:**` followed by a bullet list where useful.
  3. `## How to`: what the advisor does, as `**Steps:**` with a numbered list (bold **If ...:** for conditions), then `**Key rules:**` with bullets where useful.
  Leave out a section the document has nothing for.
- **customerContent format:** a first paragraph with the answer, then `**Conditions:**`, `**Exceptions:**`, `**By market:**` or `**How to:**` (what the client does themselves, e.g. on the website) with bullet lists where useful. No internal section, no tool, account, team or escalation path, no "advisor" wording.
- **customerFacing:** true when `customerContent` is given (the endpoint sets it then), else false.
- **Never** copy credentials (logins, passwords, codes) into an article, even an internal one: write "the shared CS account" instead.
- **contexts:** for each context type of the catalogue (Country, Channel, Customer, Product, Brand), the codes of the values the element applies to, judged from the value definitions and the document (e.g. a delivery option for France and Corsica only: `Country: FR`; something done on the brand website only: `Channel: ONLINE`).
  - Leave a type out when the element applies to all its values, or when the document doesn't say. Never guess a value from general knowledge.
  - An element that differs by value (e.g. return windows per country) is either split into one element per value group, or kept whole with the codes of every value it covers and the differences in its description. Split it when users would look up one value at a time.
  - Only codes of the catalogue are sent; a value the document uses but the catalogue lacks goes in the preview's list of values to create.

Example: name "Warranty on manufacturing defects"; questions "Is a broken zip covered by the warranty?", "How long is the warranty?", "A client's bag broke after a year: what do I do?"; summary "Manufacturing defects are covered for 2 years; accidental damage is not covered."; description: the warranty facts plus how the advisor checks the purchase date and opens the repair request; customerContent: "Your bag is covered for 2 years against manufacturing defects..." without the internal steps.
