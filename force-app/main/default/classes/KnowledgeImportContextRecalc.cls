/**
 * Recalculate Contexts (quick action Recalculate_Contexts of a Knowledge Import,
 * c/kiContextRecalc): tags each element of the import again with the context values whose
 * definitions apply to it, for when the values or their definitions changed after the import.
 * One element per call (step by step, like the Check for Existing Knowledge Articles action).
 * - start: the elements that can be recalculated (not Processed or Cancelled) and the context types with active values.
 * - recalcItem: asks the Knowledge_Import_Context_Tagging prompt which values of the current
 *   catalogue apply to the element, keeps only known codes, saves the 5 context fields and
 *   returns the changes.
 * Knowledge Import Admins only.
 */
public with sharing class KnowledgeImportContextRecalc {
    public static final String TEMPLATE = 'Knowledge_Import_Context_Tagging';
    private static final Set<String> CLOSED = new Set<String>{ 'Processed', 'Cancelled' };
    private static final Integer ELEMENT_CHARS = 12000;

    /** Set by tests: the prompt's answer. */
    @TestVisible
    static String testResponse;

    /**
     * The elements of an import whose contexts can be recalculated.
     * @param importId the Knowledge Import
     * @return types (labels of the context types with active values) and items [{id, name}]
     */
    @AuraEnabled
    public static Map<String, Object> start(Id importId) {
        KnowledgeImportUtil.requireAdmin();
        List<String> types = new List<String>();
        for (Map<String, Object> t : KnowledgeImportContexts.catalogue()) {
            if (!((List<Object>) t.get('values')).isEmpty()) types.add((String) t.get('label'));
        }
        List<Map<String, Object>> items = new List<Map<String, Object>>();
        for (Knowledge_Import_Item__c i : [
            SELECT Id, Element_Name__c FROM Knowledge_Import_Item__c
            WHERE Knowledge_Import__c = :importId AND Status__c NOT IN :CLOSED
            WITH USER_MODE ORDER BY Name LIMIT 500
        ]) {
            items.add(new Map<String, Object>{ 'id' => i.Id, 'name' => i.Element_Name__c });
        }
        return new Map<String, Object>{ 'types' => types, 'items' => items };
    }

    /**
     * Tags one element again with the current context values and saves them.
     * @param itemId the Knowledge Import Item
     * @return changed (Boolean) and changes [{type, before, after}] for each type whose codes changed
     */
    @AuraEnabled
    public static Map<String, Object> recalcItem(Id itemId) {
        KnowledgeImportUtil.requireAdmin();
        Knowledge_Import_Item__c item = item(itemId);
        if (CLOSED.contains(item.Status__c)) throw KnowledgeImportUtil.uiError('A processed or cancelled element can\'t be changed.');
        List<Map<String, Object>> catalogue = KnowledgeImportContexts.catalogue();
        if (!hasValues(catalogue)) throw KnowledgeImportUtil.uiError('No active context value exists: add them in the Knowledge Import Contexts tab.');
        try {
            String raw = testResponse != null
                ? testResponse
                : KnowledgeImportUtil.invokePrompt(TEMPLATE, new Map<String, Object>{ 'Input:Element' => elementText(item), 'Input:Contexts' => catalogueText(catalogue) });
            Map<String, String> fields = KnowledgeImportContexts.encode(known(parse(raw), catalogue), catalogue);
            Knowledge_Import_Item__c upd = new Knowledge_Import_Item__c(Id = item.Id);
            List<Map<String, Object>> changes = new List<Map<String, Object>>();
            for (Map<String, Object> t : catalogue) {
                String field = (String) t.get('field');
                String before = (String) item.get(field);
                String after = fields.get(field);
                upd.put(field, after);
                if (String.isBlank(before) && String.isBlank(after) || before == after) continue;
                changes.add(new Map<String, Object>{ 'type' => t.get('label'), 'before' => shown(before), 'after' => shown(after) });
            }
            if (!changes.isEmpty()) update as user upd;
            return new Map<String, Object>{ 'changed' => !changes.isEmpty(), 'changes' => changes };
        } catch (Exception e) {
            throw KnowledgeImportUtil.uiError(e);
        }
    }

    /** The prompt's JSON ({ "contexts": { "Country": ["FR"] } }) as codes by type. */
    @TestVisible
    static Map<String, Object> parse(String raw) {
        try {
            String body = raw == null ? '' : raw.trim();
            Map<String, Object> json = (Map<String, Object>) System.JSON.deserializeUntyped(body.substring(body.indexOf('{'), body.lastIndexOf('}') + 1));
            Object contexts = json.containsKey('contexts') ? json.get('contexts') : json;
            return contexts instanceof Map<String, Object> ? (Map<String, Object>) contexts : new Map<String, Object>();
        } catch (Exception e) {
            throw new KnowledgeImportUtil.PromptException('The context tagging returned an unreadable answer.', e);
        }
    }

    /** Only the types and codes of the catalogue: a code the prompt invented is dropped, not an error. */
    @TestVisible
    static Map<String, Object> known(Map<String, Object> codesByType, List<Map<String, Object>> catalogue) {
        Map<String, Object> out = new Map<String, Object>();
        Map<String, Map<String, Object>> byType = new Map<String, Map<String, Object>>();
        for (Map<String, Object> t : catalogue) byType.put(((String) t.get('type')).toLowerCase(), t);
        for (String rawType : codesByType.keySet()) {
            Map<String, Object> t = byType.get(rawType == null ? '' : rawType.trim().toLowerCase());
            if (t == null || !(codesByType.get(rawType) instanceof List<Object>)) continue;
            Set<String> codes = new Set<String>();
            for (Object v : (List<Object>) t.get('values')) codes.add(((String) ((Map<String, Object>) v).get('code')).toUpperCase());
            List<String> kept = new List<String>();
            for (Object c : (List<Object>) codesByType.get(rawType)) {
                String code = c == null ? '' : String.valueOf(c).trim().toUpperCase();
                if (codes.contains(code)) kept.add(code);
            }
            out.put((String) t.get('type'), kept);
        }
        return out;
    }

    /** The context types with active values, their definitions and values, for the prompt. */
    @TestVisible
    static String catalogueText(List<Map<String, Object>> catalogue) {
        List<String> blocks = new List<String>();
        for (Map<String, Object> t : catalogue) {
            List<Object> values = (List<Object>) t.get('values');
            if (values.isEmpty()) continue;
            String block = '## ' + t.get('type') + ' (' + t.get('label') + ')' + (t.get('definition') == null ? '' : ': ' + t.get('definition'));
            for (Object o : values) {
                Map<String, Object> v = (Map<String, Object>) o;
                block += '\n- ' + v.get('code') + ' = ' + v.get('name') + (String.isBlank((String) v.get('definition')) ? '' : ': ' + v.get('definition'));
            }
            blocks.add(block);
        }
        return String.join(blocks, '\n\n');
    }

    private static Boolean hasValues(List<Map<String, Object>> catalogue) {
        for (Map<String, Object> t : catalogue) {
            if (!((List<Object>) t.get('values')).isEmpty()) return true;
        }
        return false;
    }

    private static String shown(String codes) {
        return String.isBlank(codes) ? 'all' : codes.replace(';', ', ');
    }

    private static String elementText(Knowledge_Import_Item__c item) {
        List<String> parts = new List<String>{ 'Title: ' + item.Element_Name__c };
        if (String.isNotBlank(item.Summary__c)) parts.add('Summary: ' + KnowledgeImportUtil.toText(item.Summary__c));
        if (String.isNotBlank(item.Description__c)) parts.add('Internal content:\n' + KnowledgeImportUtil.toText(item.Description__c));
        if (String.isNotBlank(item.Customer_Facing_Content__c)) parts.add('Customer content:\n' + KnowledgeImportUtil.toText(item.Customer_Facing_Content__c));
        if (String.isNotBlank(item.Typical_Question__c)) parts.add('Typical questions:\n' + item.Typical_Question__c);
        if (String.isNotBlank(item.Source_Location__c)) parts.add('Source: ' + item.Source_Location__c);
        return String.join(parts, '\n\n').left(ELEMENT_CHARS);
    }

    private static Knowledge_Import_Item__c item(Id itemId) {
        List<Knowledge_Import_Item__c> rows = [
            SELECT Id, Status__c, Element_Name__c, Summary__c, Description__c, Customer_Facing_Content__c,
                Typical_Question__c, Source_Location__c, Context_1__c, Context_2__c, Context_3__c, Context_4__c, Context_5__c
            FROM Knowledge_Import_Item__c WHERE Id = :itemId WITH USER_MODE LIMIT 1
        ];
        if (rows.isEmpty()) throw KnowledgeImportUtil.uiError('This element no longer exists.');
        return rows[0];
    }
}
