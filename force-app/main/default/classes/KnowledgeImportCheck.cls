/**
 * Check for Existing Knowledge Articles (quick action Check_Knowledge of a Knowledge Import,
 * c/kiKnowledgeCheck): compares each Knowledge element of the import with the
 * org's Knowledge articles, one element per call (step by step, like the scoring steps).
 * - start: the Knowledge elements to check: status New or Need update only.
 * - checkItem: finds candidate articles with a keyword search (published and draft versions),
 *   compares them with the element (Knowledge_Import_Duplicate_Check prompt), writes the
 *   element's Knowledge Review (links to the matching articles, missing facts, differences) and
 *   sets its status: Duplicate or Missing Info in Knowledge; unchanged when no article holds it.
 * - finish: writes the "Knowledge base check" section at the end of the import's Quality Review.
 * The article object is the org's own __kav (KnowledgeImportArticle.info), never named in code.
 * Knowledge Import Admins only; articles are searched as the user.
 */
public with sharing class KnowledgeImportCheck {
    public static final String TEMPLATE = 'Knowledge_Import_Duplicate_Check';
    public static final String DUPLICATE = 'Duplicate';
    public static final String MISSING = 'Missing Info in Knowledge';
    public static final String SECTION_START = '<p><strong>Knowledge base check';

    private static final String VERDICT_DUPLICATE = 'duplicate';
    private static final String VERDICT_MISSING = 'missing';
    private static final String VERDICT_NEW = 'new';
    private static final Set<String> CLOSED = new Set<String>{ 'Processed', 'Cancelled' };
    private static final Set<String> TO_CHECK = new Set<String>{ 'New', 'Need update' };
    private static final Integer ONLINE_LIMIT = 4;
    private static final Integer DRAFT_LIMIT = 2;
    private static final Integer MAX_TERMS = 12;
    private static final Integer ARTICLE_CHARS = 5000;
    private static final Integer ELEMENT_CHARS = 12000;
    private static final Set<String> STOP_WORDS = new Set<String>{
        'what', 'when', 'where', 'which', 'with', 'from', 'that', 'this', 'there', 'their', 'have', 'does',
        'your', 'about', 'into', 'after', 'before', 'they', 'them', 'than', 'then', 'will', 'would', 'could',
        'should', 'were', 'been', 'being', 'also', 'only', 'some', 'more', 'most', 'other', 'such',
        'pour', 'avec', 'dans', 'sans', 'mais', 'elle', 'nous', 'vous', 'leur', 'sont', 'être', 'avoir',
        'comment', 'quand', 'quel', 'quelle', 'quels', 'quelles', 'est-ce'
    };

    /** Set by tests: the candidate articles the search would return. */
    @TestVisible
    static List<Candidate> testCandidates;
    /** Set by tests: the prompt's answer. */
    @TestVisible
    static String testResponse;

    /** An article found by the search. */
    public class Candidate {
        public String ref;
        public Id id;
        public String title;
        public String articleNumber;
        public String status;
        public String text;
        public Candidate(Id id, String title, String articleNumber, String status, String text) {
            this.id = id;
            this.title = title;
            this.articleNumber = articleNumber;
            this.status = status;
            this.text = text;
        }
    }

    // ── steps ───────────────────────────────────────────────────────────

    /**
     * The Knowledge elements of an import that can be checked.
     * @param importId the Knowledge Import
     * @return objectLabel and items [{id, name, status}]
     */
    @AuraEnabled
    public static Map<String, Object> start(Id importId) {
        KnowledgeImportUtil.requireAdmin();
        KnowledgeImportArticle.Info info = KnowledgeImportArticle.info();
        if (info == null) throw KnowledgeImportUtil.uiError(KnowledgeImportArticle.unavailableReason());
        List<Map<String, Object>> items = new List<Map<String, Object>>();
        for (Knowledge_Import_Item__c i : [
            SELECT Id, Element_Name__c, Status__c FROM Knowledge_Import_Item__c
            WHERE Knowledge_Import__c = :importId AND Status__c IN :TO_CHECK
            WITH USER_MODE ORDER BY Name LIMIT 500
        ]) {
            items.add(new Map<String, Object>{ 'id' => i.Id, 'name' => i.Element_Name__c, 'status' => i.Status__c });
        }
        return new Map<String, Object>{ 'objectLabel' => info.objectLabel, 'items' => items };
    }

    /**
     * Checks one Knowledge element against the existing articles and saves the result on it.
     * @param itemId the Knowledge Import Item
     * @return verdict (duplicate, missing, new), status, articles [{title, url}], missing count
     */
    @AuraEnabled
    public static Map<String, Object> checkItem(Id itemId) {
        KnowledgeImportUtil.requireAdmin();
        KnowledgeImportArticle.Info info = KnowledgeImportArticle.info();
        if (info == null) throw KnowledgeImportUtil.uiError(KnowledgeImportArticle.unavailableReason());
        Knowledge_Import_Item__c item = item(itemId);
        if (!TO_CHECK.contains(item.Status__c)) {
            throw KnowledgeImportUtil.uiError('Only elements with status New or Need update can be checked.');
        }
        try {
            List<Candidate> candidates = candidates(item, info);
            Map<String, Object> result = candidates.isEmpty() ? noArticle() : compare(item, candidates);
            String verdict = (String) result.get('verdict');
            List<Candidate> matches = (List<Candidate>) result.get('matches');
            String status = statusFor(verdict, item.Status__c);
            update as user new Knowledge_Import_Item__c(
                Id = item.Id,
                Status__c = status,
                Knowledge_Review__c = review(verdict, result, matches, candidates.size(), info).left(32768)
            );
            List<Map<String, Object>> links = new List<Map<String, Object>>();
            for (Candidate c : matches) links.add(new Map<String, Object>{ 'title' => c.title, 'url' => url(c.id, info) });
            return new Map<String, Object>{
                'verdict' => verdict,
                'status' => status,
                'articles' => links,
                'missing' => ((List<String>) result.get('missing')).size()
            };
        } catch (Exception e) {
            throw KnowledgeImportUtil.uiError(e);
        }
    }

    /**
     * Writes the Knowledge base check section at the end of the import's Quality Review (it
     * replaces the section of an earlier check).
     * @param importId the Knowledge Import
     * @return counts by verdict
     */
    @AuraEnabled
    public static Map<String, Object> finish(Id importId) {
        KnowledgeImportUtil.requireAdmin();
        List<Knowledge_Import__c> imports = [SELECT Id, Quality_Review__c FROM Knowledge_Import__c WHERE Id = :importId WITH USER_MODE LIMIT 1];
        if (imports.isEmpty()) throw KnowledgeImportUtil.uiError('This Knowledge Import no longer exists.');
        List<Knowledge_Import_Item__c> duplicateItems = new List<Knowledge_Import_Item__c>();
        List<Knowledge_Import_Item__c> missingItems = new List<Knowledge_Import_Item__c>();
        Integer checked = 0;
        for (Knowledge_Import_Item__c i : [
            SELECT Id, Element_Name__c, Status__c, Knowledge_Review__c FROM Knowledge_Import_Item__c
            WHERE Knowledge_Import__c = :importId AND Status__c NOT IN :CLOSED
            WITH USER_MODE ORDER BY Name LIMIT 500
        ]) {
            if (String.isBlank(i.Knowledge_Review__c)) continue;
            checked++;
            if (i.Status__c == DUPLICATE) duplicateItems.add(i);
            if (i.Status__c == MISSING) missingItems.add(i);
        }
        String section = section(checked, duplicateItems, missingItems);
        String existing = imports[0].Quality_Review__c == null ? '' : imports[0].Quality_Review__c;
        Integer at = existing.indexOf(SECTION_START);
        if (at >= 0) existing = existing.left(at);
        try {
            update as user new Knowledge_Import__c(Id = importId, Quality_Review__c = (existing + section).left(131072));
        } catch (Exception e) {
            throw KnowledgeImportUtil.uiError(e);
        }
        return new Map<String, Object>{
            'checked' => checked,
            'duplicates' => duplicateItems.size(),
            'missing' => missingItems.size(),
            'notFound' => checked - duplicateItems.size() - missingItems.size()
        };
    }

    // ── search ──────────────────────────────────────────────────────────

    /** Candidate articles: a keyword search on the published, then the draft versions. */
    @TestVisible
    static List<Candidate> candidates(Knowledge_Import_Item__c item, KnowledgeImportArticle.Info info) {
        List<Candidate> out = new List<Candidate>();
        if (testCandidates != null) {
            out.addAll(testCandidates);
        } else {
            String terms = searchTerms(item);
            if (String.isBlank(terms)) return out;
            List<String> fields = contentFields(info.objectApiName);
            String language = KnowledgeImportArticle.mappingOf(KnowledgeImportSetup.current()).language;
            Boolean byLanguage = String.isNotBlank(language) && hasOption(info.languages, language);
            out.addAll(search(info.objectApiName, fields, terms, 'Online', ONLINE_LIMIT, byLanguage ? language : null));
            out.addAll(search(info.objectApiName, fields, terms, 'Draft', DRAFT_LIMIT, byLanguage ? language : null));
        }
        // An article made from this element is not a duplicate of it.
        List<Candidate> kept = new List<Candidate>();
        for (Candidate c : out) {
            if (String.isNotBlank(item.Article_Id__c) && String.valueOf(c.id).left(15) == item.Article_Id__c.left(15)) continue;
            c.ref = 'A' + (kept.size() + 1);
            kept.add(c);
        }
        return kept;
    }

    private static List<Candidate> search(String objectName, List<String> fields, String terms, String status, Integer max, String language) {
        // Object and field names come from the describe, terms are letters and digits only,
        // status is a constant and the language one of the article object's picklist values.
        String query = 'FIND \'' + terms + '\' IN ALL FIELDS RETURNING ' + objectName + '(Id, ArticleNumber, PublishStatus, '
            + String.join(fields, ', ') + ' WHERE PublishStatus = \'' + status + '\''
            + (language == null ? '' : ' AND Language = \'' + String.escapeSingleQuotes(language) + '\'')
            + ' LIMIT ' + max + ')';
        List<Candidate> out = new List<Candidate>();
        for (SObject a : Search.query(query, AccessLevel.USER_MODE)[0]) {
            List<String> parts = new List<String>();
            for (String f : fields) {
                Object v = a.get(f);
                if (v == null || f == 'Title') continue;
                String text = KnowledgeImportUtil.toText(String.valueOf(v));
                if (String.isNotBlank(text)) parts.add(text);
            }
            out.add(new Candidate(a.Id, (String) a.get('Title'), (String) a.get('ArticleNumber'), status, String.join(parts, '\n\n').left(ARTICLE_CHARS)));
        }
        return out;
    }

    /** The search terms: the meaningful words of the element name and its first questions, joined by OR. */
    @TestVisible
    static String searchTerms(Knowledge_Import_Item__c item) {
        List<String> lines = String.isBlank(item.Typical_Question__c) ? new List<String>() : item.Typical_Question__c.split('\n');
        String source = (item.Element_Name__c == null ? '' : item.Element_Name__c) + ' '
            + String.join(lines.size() > 2 ? new List<String>{ lines[0], lines[1] } : lines, ' ');
        List<String> words = new List<String>();
        for (String w : source.toLowerCase().replaceAll('[^\\p{L}\\p{N}]+', ' ').split(' ')) {
            if (w.length() < 4 || STOP_WORDS.contains(w) || words.contains(w)) continue;
            words.add(w);
            if (words.size() == MAX_TERMS) break;
        }
        return String.join(words, ' OR ');
    }

    /** Title, Summary and the custom long text fields of the article object the user can read. */
    private static List<String> contentFields(String objectName) {
        List<String> out = new List<String>{ 'Title' };
        Map<String, Schema.SObjectField> fieldMap = Schema.describeSObjects(new List<String>{ objectName })[0].fields.getMap();
        if (fieldMap.containsKey('summary')) out.add('Summary');
        for (Schema.SObjectField f : fieldMap.values()) {
            Schema.DescribeFieldResult d = f.getDescribe();
            if (d.isCustom() && d.getType() == Schema.DisplayType.TEXTAREA && d.isAccessible()) out.add(d.getName());
        }
        return out;
    }

    // ── comparison ──────────────────────────────────────────────────────

    private static Map<String, Object> noArticle() {
        return new Map<String, Object>{
            'verdict' => VERDICT_NEW,
            'matches' => new List<Candidate>(),
            'notes' => new Map<String, String>(),
            'coverage' => new Map<String, String>(),
            'missing' => new List<String>(),
            'differences' => new List<String>(),
            'summary' => 'No article was found with the words of this element.'
        };
    }

    /** Asks the prompt which candidates hold the element and what they miss. */
    @TestVisible
    static Map<String, Object> compare(Knowledge_Import_Item__c item, List<Candidate> candidates) {
        List<String> blocks = new List<String>();
        Map<String, Candidate> byRef = new Map<String, Candidate>();
        for (Candidate c : candidates) {
            byRef.put(c.ref, c);
            blocks.add('[' + c.ref + '] ' + c.title + ' (article ' + c.articleNumber + ', ' + c.status + ')\n' + c.text);
        }
        String raw = testResponse != null
            ? testResponse
            : KnowledgeImportUtil.invokePrompt(TEMPLATE, new Map<String, Object>{ 'Input:Element' => elementText(item), 'Input:Articles' => String.join(blocks, '\n\n---\n\n') });
        return parse(raw, byRef);
    }

    /** The prompt's JSON as verdict, matching candidates, notes, missing facts and differences. */
    @TestVisible
    static Map<String, Object> parse(String raw, Map<String, Candidate> byRef) {
        Map<String, Object> json;
        try {
            String body = raw == null ? '' : raw.trim();
            Integer a = body.indexOf('{');
            Integer b = body.lastIndexOf('}');
            json = (Map<String, Object>) System.JSON.deserializeUntyped(body.substring(a, b + 1));
        } catch (Exception e) {
            throw new KnowledgeImportUtil.PromptException('The comparison returned an unreadable answer.', e);
        }
        List<Candidate> matches = new List<Candidate>();
        Map<String, String> notes = new Map<String, String>();
        Map<String, String> coverage = new Map<String, String>();
        for (Object o : json.get('articles') instanceof List<Object> ? (List<Object>) json.get('articles') : new List<Object>()) {
            if (!(o instanceof Map<String, Object>)) continue;
            Map<String, Object> m = (Map<String, Object>) o;
            Candidate c = byRef.get(String.valueOf(m.get('ref')));
            if (c == null || matches.contains(c)) continue;
            matches.add(c);
            notes.put(c.ref, m.get('note') == null ? '' : titled(String.valueOf(m.get('note')), byRef));
            coverage.put(c.ref, m.get('coverage') == 'full' ? 'full' : 'partial');
        }
        List<String> missingFacts = strings(json.get('missing'));
        List<String> differences = new List<String>();
        for (String d : strings(json.get('differences'))) differences.add(titled(d, byRef));
        String verdict = String.valueOf(json.get('verdict')).toLowerCase();
        // The verdict must agree with what the comparison found.
        if (matches.isEmpty()) {
            verdict = VERDICT_NEW;
        } else if (!missingFacts.isEmpty() || !differences.isEmpty()) {
            verdict = VERDICT_MISSING;
        } else if (verdict != VERDICT_MISSING) {
            verdict = VERDICT_DUPLICATE;
        }
        return new Map<String, Object>{
            'verdict' => verdict,
            'matches' => matches,
            'notes' => notes,
            'coverage' => coverage,
            'missing' => missingFacts,
            'differences' => differences,
            'summary' => json.get('summary') == null ? '' : titled(String.valueOf(json.get('summary')), byRef)
        };
    }

    /** The new status: Duplicate, Missing Info in Knowledge, or the current one (New or Need update) when no article holds it. */
    @TestVisible
    static String statusFor(String verdict, String current) {
        if (verdict == VERDICT_DUPLICATE) return DUPLICATE;
        if (verdict == VERDICT_MISSING) return MISSING;
        return current;
    }

    private static String elementText(Knowledge_Import_Item__c item) {
        List<String> parts = new List<String>{ 'Title: ' + item.Element_Name__c };
        if (String.isNotBlank(item.Summary__c)) parts.add('Summary: ' + KnowledgeImportUtil.toText(item.Summary__c));
        if (String.isNotBlank(item.Description__c)) parts.add('Internal content:\n' + KnowledgeImportUtil.toText(item.Description__c));
        if (String.isNotBlank(item.Customer_Facing_Content__c)) parts.add('Customer content:\n' + KnowledgeImportUtil.toText(item.Customer_Facing_Content__c));
        if (String.isNotBlank(item.Typical_Question__c)) parts.add('Typical questions:\n' + item.Typical_Question__c);
        return String.join(parts, '\n\n').left(ELEMENT_CHARS);
    }

    // ── review texts ────────────────────────────────────────────────────

    /** The element's Knowledge Review (rich text). */
    @TestVisible
    static String review(String verdict, Map<String, Object> result, List<Candidate> matches, Integer searched, KnowledgeImportArticle.Info info) {
        String label = verdict == VERDICT_DUPLICATE ? 'Already in Knowledge' : (verdict == VERDICT_MISSING ? 'Missing info in Knowledge' : 'Not found in Knowledge');
        String html = '<p><strong>' + label + '</strong> (' + searched + ' article(s) compared on ' + System.today().format() + ')</p>';
        String summary = (String) result.get('summary');
        if (String.isNotBlank(summary)) html += '<p>' + summary.escapeHtml4() + '</p>';
        if (!matches.isEmpty()) {
            Map<String, String> notes = (Map<String, String>) result.get('notes');
            Map<String, String> coverage = (Map<String, String>) result.get('coverage');
            html += '<p><strong>Existing articles:</strong></p><ul>';
            for (Candidate c : matches) {
                html += '<li><a href="' + url(c.id, info) + '" target="_blank">' + String.valueOf(c.title).escapeHtml4() + '</a> ('
                    + c.articleNumber + ', ' + c.status + ', ' + (coverage.get(c.ref) == 'full' ? 'holds it all' : 'holds part of it') + ')'
                    + (String.isBlank(notes.get(c.ref)) ? '' : ': ' + notes.get(c.ref).escapeHtml4()) + '</li>';
            }
            html += '</ul>';
        }
        html += bullets('Missing in the articles:', (List<String>) result.get('missing'));
        html += bullets('Stated differently:', (List<String>) result.get('differences'));
        return html;
    }

    /** The Knowledge base check section of the import's Quality Review. */
    @TestVisible
    static String section(Integer checked, List<Knowledge_Import_Item__c> duplicateItems, List<Knowledge_Import_Item__c> missingItems) {
        String html = SECTION_START + ':</strong> ' + checked + ' element(s) checked on ' + System.today().format() + ': '
            + duplicateItems.size() + ' already in Knowledge, ' + missingItems.size() + ' with missing info, '
            + (checked - duplicateItems.size() - missingItems.size()) + ' not found.</p>';
        if (!missingItems.isEmpty()) {
            html += '<p><strong>Missing info in Knowledge:</strong></p><ol>';
            for (Knowledge_Import_Item__c i : missingItems) html += '<li><strong>' + itemLink(i) + '</strong>' + i.Knowledge_Review__c + '</li>';
            html += '</ol>';
        }
        if (!duplicateItems.isEmpty()) {
            html += '<p><strong>Duplicates</strong> (already in Knowledge):</p><ol>';
            for (Knowledge_Import_Item__c i : duplicateItems) html += '<li><strong>' + itemLink(i) + '</strong>' + i.Knowledge_Review__c + '</li>';
            html += '</ol>';
        }
        return html;
    }

    private static String itemLink(Knowledge_Import_Item__c i) {
        return '<a href="/' + i.Id + '" target="_blank">' + String.valueOf(i.Element_Name__c).escapeHtml4() + '</a>';
    }

    private static String bullets(String title, List<String> lines) {
        if (lines == null || lines.isEmpty()) return '';
        String html = '<p><strong>' + title + '</strong></p><ul>';
        for (String l : lines) html += '<li>' + l.escapeHtml4() + '</li>';
        return html + '</ul>';
    }

    private static String url(Id articleId, KnowledgeImportArticle.Info info) {
        return '/lightning/r/' + info.objectApiName + '/' + articleId + '/view';
    }

    /** The text with the prompt's article references ([A1], A1) replaced by the article titles. */
    @TestVisible
    static String titled(String text, Map<String, Candidate> byRef) {
        if (String.isBlank(text)) return text;
        Matcher m = Pattern.compile('\\[?\\b(A\\d{1,2})\\b\\]?').matcher(text);
        String out = '';
        Integer last = 0;
        while (m.find()) {
            Candidate c = byRef.get(m.group(1));
            out += text.substring(last, m.start()) + (c == null ? m.group() : '"' + c.title + '"');
            last = m.end();
        }
        return out + text.substring(last);
    }

    private static List<String> strings(Object o) {
        List<String> out = new List<String>();
        if (!(o instanceof List<Object>)) return out;
        for (Object v : (List<Object>) o) {
            if (v != null && String.isNotBlank(String.valueOf(v))) out.add(String.valueOf(v).trim());
        }
        return out;
    }

    private static Boolean hasOption(List<Map<String, Object>> options, String value) {
        for (Map<String, Object> o : options) {
            if (o.get('value') == value) return true;
        }
        return false;
    }

    private static Knowledge_Import_Item__c item(Id itemId) {
        List<Knowledge_Import_Item__c> rows = [
            SELECT Id, Status__c, Article_Id__c, Element_Name__c, Summary__c, Description__c,
                Customer_Facing_Content__c, Typical_Question__c
            FROM Knowledge_Import_Item__c WHERE Id = :itemId WITH USER_MODE LIMIT 1
        ];
        if (rows.isEmpty()) throw KnowledgeImportUtil.uiError('This element no longer exists.');
        return rows[0];
    }
}
