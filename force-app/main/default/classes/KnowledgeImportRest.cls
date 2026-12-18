/**
 * Saves the Knowledge elements the knowledge-import Claude Code skill extracted from a file.
 *
 * POST /services/apexrest/knowledgeimport/v1
 *   { fileName,
 *     items: [{ elementName, typicalQuestions: [...] (3-5 recommended, max 10; a typicalQuestion
 *               string is also accepted), summary, sourceLocation,
 *               description (the internal knowledge), customerContent (the version that can be
 *               shared with customers, in its own field),
 *               customerFacing (true = shareable with customers; also true when customerContent
 *               is given), type (optional; only Knowledge is accepted),
 *               comment (reviewer notes, e.g. contradictions in the source),
 *               contexts: { "Country": ["FR","UK"], "Channel": ["ONLINE"] } }] }
 *   -> 201 { importId, itemIds: [...] }
 *   quality (optional): { status: Passed|Warnings|Failed, review: "<html summary>", pageCount } on
 *   the body, and { verdict: Pass|Minor issues|Fail, completeness: 1-5, accuracy: 1-5, notes (rich
 *   text), headline (one line, e.g. "1 contradiction, 2 ambiguities") } on each item: the skill's quality check (page coverage, counts, LLM-as-a-judge).
 *   contexts: codes of active Knowledge_Import_Context__c values by Context
 *   Type, stored in Context_1__c..Context_5__c (KnowledgeImportContexts); an unknown code is a 400.
 *
 * GET /services/apexrest/knowledgeimport/v1
 *   -> 200 { contexts: [{ type, label, field, definition, values: [{ code, name, definition }] }] }
 *   The context catalogue the skill tags Knowledge elements with.
 *
 * One Knowledge_Import__c per file and one Knowledge_Import_Item__c per element, all or nothing.
 * The file itself is not sent here (Apex heap and request size limits): the skill attaches it
 * afterwards as a ContentVersion whose FirstPublishLocationId is the returned importId.
 * Knowledge Import Admins only.
 */
@RestResource(urlMapping='/knowledgeimport/v1/*')
global with sharing class KnowledgeImportRest {
    @HttpGet
    global static void catalogue() {
        RestResponse res = RestContext.response;
        res.addHeader('Content-Type', 'application/json');
        if (!KnowledgeImportUtil.isAdmin()) {
            fail(403, KnowledgeImportUtil.ADMIN_ONLY);
            return;
        }
        res.statusCode = 200;
        res.responseBody = Blob.valueOf(JSON.serialize(new Map<String, Object>{ 'contexts' => KnowledgeImportContexts.catalogue() }));
    }

    @HttpPost
    global static void post() {
        RestResponse res = RestContext.response;
        res.addHeader('Content-Type', 'application/json');
        if (!KnowledgeImportUtil.isAdmin()) {
            fail(403, KnowledgeImportUtil.ADMIN_ONLY);
            return;
        }
        Map<String, Object> body;
        try {
            RestRequest req = RestContext.request;
            body = (Map<String, Object>) JSON.deserializeUntyped(req.requestBody == null ? '' : req.requestBody.toString());
        } catch (Exception e) {
            fail(400, 'The body must be a JSON object.');
            return;
        }
        Savepoint sp = Database.setSavepoint();
        try {
            Map<String, Object> out = save(body);
            res.statusCode = 201;
            res.responseBody = Blob.valueOf(JSON.serialize(out));
        } catch (ImportException e) {
            Database.rollback(sp);
            fail(400, e.getMessage());
        } catch (Exception e) {
            Database.rollback(sp);
            fail(500, e.getMessage());
        }
    }

    @TestVisible
    static Map<String, Object> save(Map<String, Object> body) {
        String fileName = str(body, 'fileName');
        if (String.isBlank(fileName)) throw new ImportException('fileName is required.');

        List<Knowledge_Import_Item__c> items = new List<Knowledge_Import_Item__c>();
        List<Map<String, Object>> contextCatalogue;
        Integer row = 0;
        for (Object o : listOf(body, 'items')) {
            row++;
            if (!(o instanceof Map<String, Object>)) throw new ImportException('Item ' + row + ' is not an object.');
            Map<String, Object> m = (Map<String, Object>) o;
            String name = str(m, 'elementName');
            if (String.isBlank(name)) throw new ImportException('Item ' + row + ': elementName is required.');
            if (!isKnowledge(str(m, 'type'))) {
                throw new ImportException('Item ' + row + ': only Knowledge elements can be imported (type "' + str(m, 'type') + '").');
            }
            Knowledge_Import_Item__c item = new Knowledge_Import_Item__c(
                Element_Name__c = name.abbreviate(255),
                Status__c = 'New',
                Typical_Question__c = questions(m, row),
                Description__c = str(m, 'description'),
                Summary__c = str(m, 'summary'),
                // The customer version is kept apart from the internal knowledge.
                Customer_Facing_Content__c = str(m, 'customerContent'),
                Customer_Facing__c = isTrue(m.get('customerFacing')) || String.isNotBlank(str(m, 'customerContent')),
                Source_Location__c = String.isBlank(str(m, 'sourceLocation')) ? null : str(m, 'sourceLocation').abbreviate(255),
                // Reviewer notes (e.g. contradictions found in the source), kept out of the content.
                Comment__c = String.isBlank(str(m, 'comment')) ? null : str(m, 'comment')
            );
            Object contexts = m.get('contexts');
            if (contexts != null) {
                if (!(contexts instanceof Map<String, Object>)) throw new ImportException('Item ' + row + ': contexts must be an object of codes by context type.');
                if (contextCatalogue == null) contextCatalogue = KnowledgeImportContexts.catalogue();
                try {
                    Map<String, String> fields = KnowledgeImportContexts.encode((Map<String, Object>) contexts, contextCatalogue);
                    for (String f : fields.keySet()) item.put(f, fields.get(f));
                } catch (KnowledgeImportContexts.ContextException e) {
                    throw new ImportException('Item ' + row + ' (' + name.abbreviate(60) + '): ' + e.getMessage());
                }
            }
            Object q = m.get('quality');
            if (q != null) {
                if (!(q instanceof Map<String, Object>)) throw new ImportException('Item ' + row + ': quality must be an object.');
                Map<String, Object> qm = (Map<String, Object>) q;
                item.Quality_Verdict__c = pickValue(str(qm, 'verdict'), ITEM_VERDICTS, 'Item ' + row + ': verdict');
                item.Completeness_Score__c = score(qm.get('completeness'), 'Item ' + row + ': completeness');
                item.Accuracy_Score__c = score(qm.get('accuracy'), 'Item ' + row + ': accuracy');
                item.Quality_Notes__c = String.isBlank(str(qm, 'notes')) ? null : str(qm, 'notes').abbreviate(32768);
                // A detected issue gets a one-line alert in the Comment, where reviewers look first;
                // the findings themselves stay in Quality Notes (no duplicate).
                if (item.Quality_Verdict__c == 'Minor issues' || item.Quality_Verdict__c == 'Fail') {
                    String headline = String.isBlank(str(qm, 'headline')) ? '' : str(qm, 'headline').normalizeSpace().removeEnd('.') + '. ';
                    String finding = 'Quality check (' + item.Quality_Verdict__c + '): ' + headline + 'See Quality Notes.';
                    item.Comment__c = String.isBlank(item.Comment__c) ? finding : finding + '\n\n' + item.Comment__c;
                }
            }
            items.add(item);
        }

        Knowledge_Import__c imp = new Knowledge_Import__c(
            File_Name__c = fileName.abbreviate(255),
            Import_Date__c = System.now()
        );
        Object quality = body.get('quality');
        if (quality != null) {
            if (!(quality instanceof Map<String, Object>)) throw new ImportException('quality must be an object.');
            Map<String, Object> qm = (Map<String, Object>) quality;
            imp.Quality_Status__c = pickValue(str(qm, 'status'), IMPORT_STATUSES, 'quality.status');
            imp.Quality_Review__c = str(qm, 'review');
            Object pages = qm.get('pageCount');
            if (pages != null) {
                try {
                    imp.Page_Count__c = Integer.valueOf(String.valueOf(pages));
                } catch (Exception e) {
                    throw new ImportException('quality.pageCount must be a number.');
                }
            }
        }
        insert as user imp;
        for (Knowledge_Import_Item__c i : items) i.Knowledge_Import__c = imp.Id;
        insert as user items;

        List<Id> itemIds = new List<Id>();
        for (Knowledge_Import_Item__c i : items) itemIds.add(i.Id);
        return new Map<String, Object>{ 'importId' => imp.Id, 'itemIds' => itemIds };
    }

    static final List<String> IMPORT_STATUSES = new List<String>{ 'Passed', 'Warnings', 'Failed' };
    static final List<String> ITEM_VERDICTS = new List<String>{ 'Pass', 'Minor issues', 'Fail' };

    /** The allowed value matching raw (case-insensitive), null when blank; anything else is a 400. */
    @TestVisible
    static String pickValue(String raw, List<String> allowed, String what) {
        if (String.isBlank(raw)) return null;
        for (String a : allowed) {
            if (a.equalsIgnoreCase(raw.trim())) return a;
        }
        throw new ImportException(what + ' must be one of ' + String.join(allowed, ', ') + '.');
    }

    @TestVisible
    static Boolean isTrue(Object v) {
        return v == true || (v instanceof String && ((String) v).trim().equalsIgnoreCase('true'));
    }

    /** A judge score from 1 to 5, null when absent; anything else is a 400. */
    @TestVisible
    static Integer score(Object raw, String what) {
        if (raw == null || String.isBlank(String.valueOf(raw))) return null;
        Integer v;
        try {
            v = Integer.valueOf(String.valueOf(raw));
        } catch (Exception e) {
            v = null;
        }
        if (v == null || v < 1 || v > 5) throw new ImportException(what + ' must be a score from 1 to 5.');
        return v;
    }

    /** True when the item type is blank or Knowledge (case-insensitive): the only content this import takes. */
    @TestVisible
    static Boolean isKnowledge(String raw) {
        return String.isBlank(raw) || raw.trim().equalsIgnoreCase('Knowledge');
    }

    public static final Integer MAX_QUESTIONS = 10;

    /** The typical questions, one per line: typicalQuestions (a list) or typicalQuestion (a string). */
    private static String questions(Map<String, Object> m, Integer row) {
        Object raw = m.get('typicalQuestions');
        if (raw == null) return str(m, 'typicalQuestion');
        if (!(raw instanceof List<Object>)) throw new ImportException('Item ' + row + ': typicalQuestions must be a list of questions.');
        List<String> out = new List<String>();
        Set<String> seen = new Set<String>();
        for (Object q : (List<Object>) raw) {
            String s = q == null ? '' : String.valueOf(q).normalizeSpace();
            if (String.isNotBlank(s) && seen.add(s.toLowerCase())) out.add(s);
        }
        if (out.size() > MAX_QUESTIONS) throw new ImportException('Item ' + row + ': at most ' + MAX_QUESTIONS + ' typical questions (3 to 5 recommended).');
        return out.isEmpty() ? null : String.join(out, '\n');
    }

    private static String str(Map<String, Object> m, String key) {
        Object v = m == null ? null : m.get(key);
        return v == null ? null : String.valueOf(v);
    }

    private static List<Object> listOf(Map<String, Object> m, String key) {
        Object v = m == null ? null : m.get(key);
        if (v == null) return new List<Object>();
        if (!(v instanceof List<Object>)) throw new ImportException(key + ' must be a list.');
        return (List<Object>) v;
    }

    private static void fail(Integer status, String message) {
        RestContext.response.statusCode = status;
        RestContext.response.responseBody = Blob.valueOf(JSON.serialize(new Map<String, Object>{ 'error' => message }));
    }

    public class ImportException extends Exception {}
}
