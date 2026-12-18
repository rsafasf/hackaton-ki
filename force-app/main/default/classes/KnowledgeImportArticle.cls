/**
 * Knowledge articles from Knowledge Import Items.
 * - Create Draft Article (c/kiCreateArticle, quick action Create_Draft_Article): creates a
 *   draft article from the item, then marks the item Processed with the article's version Id.
 * - Knowledge Import Setup tab (c/kiArticleSetup): the mapping item field => article field, the
 *   record type and the language, stored as JSON on the Knowledge_Import_Setup__mdt record
 *   (Article_Mapping__c).
 * The article object is the org's own __kav (Knowledge__kav, or another name chosen when the org
 * enabled Lightning Knowledge): it is found at run time, never named in code or metadata.
 * Knowledge Import Admins only; the article is created as the user (Knowledge user needed).
 */
public with sharing class KnowledgeImportArticle {
    public static final String MAPPING_FIELD = 'Article_Mapping__c';
    public static final String PROCESSED = 'Processed';

    /** The item fields an article field can take its value from (in the order offered). */
    @TestVisible
    static final List<String> SOURCES = new List<String>{
        'Element_Name__c', 'Summary__c', 'Description__c', 'Customer_Facing_Content__c', 'Typical_Question__c',
        'Source_Location__c', 'Context_1__c', 'Context_2__c', 'Context_3__c', 'Context_4__c', 'Context_5__c'
    };
    /** Article fields the page sets itself. */
    private static final Set<String> RESERVED = new Set<String>{ 'urlname', 'language' };
    private static final Set<Schema.DisplayType> TEXT_TYPES = new Set<Schema.DisplayType>{
        Schema.DisplayType.STRING, Schema.DisplayType.TEXTAREA, Schema.DisplayType.URL,
        Schema.DisplayType.EMAIL, Schema.DisplayType.PHONE
    };

    // ── model ───────────────────────────────────────────────────────────

    public class FieldMap {
        @AuraEnabled public String source;
        @AuraEnabled public String target;
    }

    public class Mapping {
        @AuraEnabled public String recordType;
        @AuraEnabled public String language;
        @AuraEnabled public List<FieldMap> fields = new List<FieldMap>();
    }

    /** An article field that can be filled. */
    public class Target {
        @AuraEnabled public String value;
        @AuraEnabled public String label;
        @AuraEnabled public Boolean rich = false;
        @AuraEnabled public Integer length;
        public Target(String value, String label, Boolean rich, Integer length) {
            this.value = value;
            this.label = label;
            this.rich = rich;
            this.length = length;
        }
    }

    /** What the org's article object offers. */
    public class Info {
        @AuraEnabled public String objectApiName;
        @AuraEnabled public String objectLabel;
        @AuraEnabled public List<Map<String, Object>> recordTypes = new List<Map<String, Object>>();
        @AuraEnabled public List<Map<String, Object>> languages = new List<Map<String, Object>>();
        @AuraEnabled public String defaultLanguage;
        public Map<String, Target> targets = new Map<String, Target>();
        public Map<String, Id> recordTypeIds = new Map<String, Id>();
    }

    /** Set by tests: the article object (an org without Knowledge has none). */
    @TestVisible
    static Info testInfo;
    /** Set by tests: the Id the insert would return (tests can't rely on the running user being a Knowledge user). */
    @TestVisible
    static Id testArticleId;
    /** Set by tests: the values the last createDraft put on the article. */
    @TestVisible
    static Map<String, Object> lastValues;

    private static Info cachedInfo;
    private static Boolean infoRead = false;

    // ── Knowledge Import Setup ──────────────────────────────────────────

    /** The stored mapping and what it can use. */
    @AuraEnabled
    public static Map<String, Object> getSetup() {
        KnowledgeImportUtil.requireAdmin();
        Info info = info();
        Knowledge_Import_Setup__mdt setup = KnowledgeImportSetup.current();
        Map<String, Object> out = new Map<String, Object>{
            'available' => info != null,
            'sources' => sources(),
            'mapping' => mappingOf(setup),
            'stored' => setup != null && String.isNotBlank((String) setup.get(MAPPING_FIELD))
        };
        if (info != null) {
            out.put('objectApiName', info.objectApiName);
            out.put('objectLabel', info.objectLabel);
            out.put('recordTypes', info.recordTypes);
            out.put('languages', info.languages);
            out.put('defaultLanguage', info.defaultLanguage);
            out.put('targets', info.targets.values());
        }
        return out;
    }

    /** Validates and saves the mapping (Metadata API deployment); returns the deployment Id. */
    @AuraEnabled
    public static String saveSetup(String mappingJson) {
        KnowledgeImportUtil.requireAdmin();
        Info info = info();
        if (info == null) throw KnowledgeImportUtil.uiError(notEnabled());
        Mapping m;
        try {
            m = String.isBlank(mappingJson) ? null : (Mapping) JSON.deserialize(mappingJson, Mapping.class);
        } catch (Exception e) {
            throw KnowledgeImportUtil.uiError('The mapping is not valid JSON.');
        }
        String problem = validate(m, info);
        if (problem != null) throw KnowledgeImportUtil.uiError(problem);
        try {
            return KnowledgeImportSetup.save(new Map<String, Object>{ MAPPING_FIELD => m == null ? null : JSON.serializePretty(clean(m)) });
        } catch (Exception e) {
            throw KnowledgeImportUtil.uiError(e);
        }
    }

    /** Why a mapping can't be used, or null. */
    @TestVisible
    static String validate(Mapping m, Info info) {
        if (m == null) return null;
        if (String.isNotBlank(m.recordType) && !info.recordTypeIds.containsKey(m.recordType)) {
            return 'The record type ' + m.recordType + ' does not exist on ' + info.objectLabel + ' or is not available to you.';
        }
        if (String.isNotBlank(m.language) && !hasOption(info.languages, m.language)) {
            return 'The language ' + m.language + ' is not a Knowledge language of this org.';
        }
        Set<String> sources = new Set<String>(SOURCES);
        for (FieldMap f : m.fields == null ? new List<FieldMap>() : m.fields) {
            if (String.isBlank(f.source) && String.isBlank(f.target)) continue;
            if (String.isBlank(f.source) || !sources.contains(f.source)) return 'Pick the Knowledge Import Item field of each row.';
            if (String.isBlank(f.target) || !info.targets.containsKey(f.target)) {
                return 'Pick the article field of each row' + (String.isBlank(f.target) ? '.' : ': ' + f.target + ' is not a text field you can edit on ' + info.objectLabel + '.');
            }
        }
        return null;
    }

    // ── Create Draft Article ────────────────────────────────────────────

    /** Null when articles can be created, else why not. */
    public static String unavailableReason() {
        return info() == null ? notEnabled() : null;
    }

    /** What the article will hold: record type, language and each mapped field with its value. */
    public static Map<String, Object> preview(Id itemId) {
        Info info = info();
        if (info == null) return new Map<String, Object>{ 'error' => notEnabled() };
        Mapping m = mappingOf(KnowledgeImportSetup.current());
        String problem = validate(m, info);
        if (problem != null) return new Map<String, Object>{ 'error' => problem + ' Fix it on the Knowledge Import Setup tab.' };
        Knowledge_Import_Item__c item = item(itemId);
        Map<String, Object> values = values(item, m, info);
        List<Map<String, Object>> rows = new List<Map<String, Object>>();
        for (String target : values.keySet()) {
            Target t = info.targets.get(target);
            String v = (String) values.get(target);
            rows.add(new Map<String, Object>{
                'target' => target,
                'label' => t.label,
                'value' => (t.rich ? KnowledgeImportUtil.toText(v) : v).abbreviate(300)
            });
        }
        return new Map<String, Object>{
            'objectApiName' => info.objectApiName,
            'objectLabel' => info.objectLabel,
            'recordType' => labelOf(info.recordTypes, m.recordType),
            'language' => labelOf(info.languages, languageOf(m, info)),
            'title' => (String) values.get('Title'),
            'fields' => rows
        };
    }

    /** The element and the article Create Draft Article will make from it (c/kiCreateArticle). */
    @AuraEnabled
    public static Map<String, Object> load(Id itemId) {
        KnowledgeImportUtil.requireAdmin();
        Knowledge_Import_Item__c item = item(itemId);
        String blocked = blockedReason(item);
        Map<String, Object> out = new Map<String, Object>{
            'name' => item.Element_Name__c,
            'status' => item.Status__c,
            'articleTitle' => item.Article_Title__c,
            'articleId' => item.Article_Id__c,
            'blocked' => blocked
        };
        if (blocked == null) out.put('article', preview(item.Id));
        return out;
    }

    /** Why no article can be created from the element (closed status, no Knowledge), or null. */
    public static String blockedReason(Knowledge_Import_Item__c item) {
        if (item.Status__c == PROCESSED) return 'This element is already processed: its draft article exists.';
        if (item.Status__c == 'Cancelled') return 'This element is cancelled.';
        if (item.Status__c == 'Duplicate') return 'This element is already in Knowledge (Duplicate): set it back to New or Need update to create an article anyway.';
        return unavailableReason();
    }

    /** Creates the draft article (the Title given wins over the mapped one) and processes the item. */
    @AuraEnabled
    public static Map<String, Object> createDraft(Id itemId, String title) {
        KnowledgeImportUtil.requireAdmin();
        Knowledge_Import_Item__c item = item(itemId);
        String blocked = blockedReason(item);
        if (blocked != null) throw KnowledgeImportUtil.uiError(blocked);
        Info info = info();
        Mapping m = mappingOf(KnowledgeImportSetup.current());
        String problem = validate(m, info);
        if (problem != null) throw KnowledgeImportUtil.uiError(problem);

        Map<String, Object> values = values(item, m, info);
        if (String.isNotBlank(title)) values.put('Title', title.trim().left(255));
        if (String.isBlank((String) values.get('Title'))) throw KnowledgeImportUtil.uiError('Give the article a title.');
        values.put('UrlName', urlName((String) values.get('Title')));
        values.put('Language', languageOf(m, info));
        lastValues = values;

        Savepoint sp = Database.setSavepoint();
        try {
            Id articleId = testArticleId;
            if (articleId == null) {
                SObject article = Schema.getGlobalDescribe().get(info.objectApiName).newSObject();
                if (String.isNotBlank(m.recordType)) article.put('RecordTypeId', info.recordTypeIds.get(m.recordType));
                for (String f : values.keySet()) article.put(f, values.get(f));
                Database.insert(article, AccessLevel.USER_MODE);
                articleId = article.Id;
            }
            return markProcessed(item, articleId, (String) values.get('Title'), info.objectApiName);
        } catch (Exception e) {
            Database.rollback(sp);
            throw KnowledgeImportUtil.uiError(e);
        }
    }

    /** Marks the item Processed with the article it produced (object API name, title, Id). */
    @TestVisible
    static Map<String, Object> markProcessed(Knowledge_Import_Item__c item, Id articleId, String title, String objectApiName) {
        Database.update(new Knowledge_Import_Item__c(
            Id = item.Id,
            Status__c = PROCESSED,
            Processed_Date__c = System.now(),
            Article_Object__c = objectApiName,
            Article_Title__c = title == null ? null : title.left(255),
            Article_Id__c = articleId
        ), AccessLevel.USER_MODE);
        return new Map<String, Object>{ 'recordId' => articleId, 'recordName' => title, 'objectApiName' => objectApiName };
    }

    // ── helpers ─────────────────────────────────────────────────────────

    /**
     * The article field values, in mapping order: rich text fields take HTML, plain fields plain
     * text; several rows on one field are joined; each value is cut to the field's length.
     */
    @TestVisible
    static Map<String, Object> values(Knowledge_Import_Item__c item, Mapping m, Info info) {
        Map<String, List<String>> parts = new Map<String, List<String>>();
        for (FieldMap f : m.fields) {
            if (String.isBlank(f.source) || String.isBlank(f.target)) continue;
            String raw = (String) item.get(f.source);
            if (String.isBlank(raw)) continue;
            Target t = info.targets.get(f.target);
            Boolean html = KnowledgeImportUtil.isHtml(raw);
            String v = t.rich ? (html ? raw : '<p>' + KnowledgeImportUtil.toHtml(raw) + '</p>') : (html ? KnowledgeImportUtil.toText(raw) : raw.trim());
            if (!parts.containsKey(f.target)) parts.put(f.target, new List<String>());
            parts.get(f.target).add(v);
        }
        Map<String, Object> out = new Map<String, Object>();
        // Title is required on an article: the element name when no row fills it.
        if (!parts.containsKey('Title') && info.targets.containsKey('Title') && String.isNotBlank(item.Element_Name__c)) {
            parts.put('Title', new List<String>{ item.Element_Name__c.trim() });
        }
        for (String target : parts.keySet()) {
            Target t = info.targets.get(target);
            String v = String.join(parts.get(target), t.rich ? '' : '\n\n');
            if (t.length != null && t.length > 0 && v.length() > t.length) v = v.abbreviate(t.length);
            out.put(target, v);
        }
        return out;
    }

    /** The stored mapping, or the default one (Title from Element Name, Summary from Summary). */
    @TestVisible
    public static Mapping mappingOf(Knowledge_Import_Setup__mdt setup) {
        String raw = setup == null ? null : (String) setup.get(MAPPING_FIELD);
        if (String.isNotBlank(raw)) {
            try {
                Mapping m = (Mapping) JSON.deserialize(raw, Mapping.class);
                if (m.fields == null) m.fields = new List<FieldMap>();
                return m;
            } catch (Exception e) {
                // An unreadable value falls back to the default mapping.
            }
        }
        Mapping m = new Mapping();
        m.fields.add(row('Element_Name__c', 'Title'));
        m.fields.add(row('Summary__c', 'Summary'));
        return m;
    }

    private static Mapping clean(Mapping m) {
        Mapping out = new Mapping();
        out.recordType = String.isBlank(m.recordType) ? null : m.recordType;
        out.language = String.isBlank(m.language) ? null : m.language;
        for (FieldMap f : m.fields == null ? new List<FieldMap>() : m.fields) {
            if (String.isNotBlank(f.source) && String.isNotBlank(f.target)) out.fields.add(row(f.source, f.target));
        }
        return out;
    }

    @TestVisible
    static FieldMap row(String source, String target) {
        FieldMap f = new FieldMap();
        f.source = source;
        f.target = target;
        return f;
    }

    /** The item fields offered as sources, with their labels. */
    private static List<Map<String, Object>> sources() {
        Map<String, Schema.SObjectField> fields = Schema.SObjectType.Knowledge_Import_Item__c.fields.getMap();
        List<Map<String, Object>> out = new List<Map<String, Object>>();
        for (String s : SOURCES) {
            out.add(new Map<String, Object>{ 'value' => s, 'label' => fields.get(s).getDescribe().getLabel() });
        }
        return out;
    }

    /** The org's article object, or null when Lightning Knowledge is not enabled. */
    @TestVisible
    public static Info info() {
        if (testInfo != null) return testInfo;
        if (infoRead) return cachedInfo;
        infoRead = true;
        // The global describe keys are the object names: an org has one article object at most.
        for (String name : Schema.getGlobalDescribe().keySet()) {
            if (!name.endsWithIgnoreCase('__kav')) continue;
            cachedInfo = describe(name);
            break;
        }
        return cachedInfo;
    }

    private static Info describe(String objectName) {
        Schema.DescribeSObjectResult d = Schema.describeSObjects(new List<String>{ objectName })[0];
        Info info = new Info();
        info.objectApiName = d.getName();
        info.objectLabel = d.getLabel();
        for (Schema.RecordTypeInfo rt : d.getRecordTypeInfos()) {
            if (rt.isMaster() || !rt.isActive() || !rt.isAvailable()) continue;
            info.recordTypes.add(option(rt.getName(), rt.getDeveloperName()));
            info.recordTypeIds.put(rt.getDeveloperName(), rt.getRecordTypeId());
        }
        for (Schema.SObjectField f : d.fields.getMap().values()) {
            Schema.DescribeFieldResult fd = f.getDescribe();
            if (fd.getName() == 'Language') {
                for (Schema.PicklistEntry e : fd.getPicklistValues()) {
                    if (!e.isActive()) continue;
                    info.languages.add(option(e.getLabel(), e.getValue()));
                    if (e.isDefaultValue() && info.defaultLanguage == null) info.defaultLanguage = e.getValue();
                }
                continue;
            }
            if (!fd.isCreateable() || !TEXT_TYPES.contains(fd.getType()) || RESERVED.contains(fd.getName().toLowerCase()) || fd.getName().endsWith('__s')) continue;
            info.targets.put(fd.getName(), new Target(fd.getName(), fd.getLabel(), fd.isHtmlFormatted(), fd.getLength()));
        }
        if (info.defaultLanguage == null && !info.languages.isEmpty()) info.defaultLanguage = (String) info.languages[0].get('value');
        return info;
    }

    private static Knowledge_Import_Item__c item(Id itemId) {
        List<Knowledge_Import_Item__c> rows = Database.query(
            'SELECT Id, Status__c, Article_Id__c, Article_Title__c, ' + String.join(SOURCES, ', ')
            + ' FROM Knowledge_Import_Item__c WHERE Id = :itemId WITH USER_MODE'
        );
        if (rows.isEmpty()) throw KnowledgeImportUtil.uiError('This element no longer exists.');
        return rows[0];
    }

    private static String languageOf(Mapping m, Info info) {
        return String.isNotBlank(m.language) ? m.language : (info.defaultLanguage == null ? UserInfo.getLanguage() : info.defaultLanguage);
    }

    /** A unique URL name: the title's letters and digits joined by hyphens, plus a short random suffix. */
    @TestVisible
    static String urlName(String title) {
        String slug = String.valueOf(title == null ? '' : title).replaceAll('[^A-Za-z0-9]+', '-').replaceAll('^-+|-+$', '').left(200);
        String suffix = EncodingUtil.convertToHex(Crypto.generateAesKey(128)).left(8);
        return (String.isBlank(slug) ? 'article' : slug) + '-' + suffix;
    }

    private static String notEnabled() {
        return 'Lightning Knowledge is not enabled in this org: no article can be created.';
    }

    private static Boolean hasOption(List<Map<String, Object>> options, String value) {
        for (Map<String, Object> o : options) {
            if (o.get('value') == value) return true;
        }
        return false;
    }

    private static String labelOf(List<Map<String, Object>> options, String value) {
        if (String.isBlank(value)) return null;
        for (Map<String, Object> o : options) {
            if (o.get('value') == value) return (String) o.get('label');
        }
        return value;
    }

    private static Map<String, Object> option(String label, String value) {
        return new Map<String, Object>{ 'label' => label, 'value' => value };
    }
}
