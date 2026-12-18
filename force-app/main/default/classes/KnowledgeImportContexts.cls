/**
 * Context values of Knowledge elements (Knowledge Import Items): which countries, purchase channels,
 * customer segments, product categories or brands an element applies to. The values are
 * Knowledge_Import_Context__c records; each Context Type fills one item field with the codes of
 * the values that apply, separated by ; (Country = Context_1__c ... Brand = Context_5__c).
 * Blank = not restricted. Used by KnowledgeImportRest (catalogue and import) and by the
 * c/kiItemContexts component of the item page. Knowledge Import Admins only.
 */
public with sharing class KnowledgeImportContexts {
    /** Context Type (picklist value) -> item field, in the fixed order of the types. */
    public static final Map<String, String> FIELD_BY_TYPE = new Map<String, String>{
        'Country' => 'Context_1__c',
        'Channel' => 'Context_2__c',
        'Customer' => 'Context_3__c',
        'Product' => 'Context_4__c',
        'Brand' => 'Context_5__c'
    };
    /** The types in their fixed order (a Map's key order is not guaranteed). */
    public static final List<String> TYPE_ORDER = new List<String>{ 'Country', 'Channel', 'Customer', 'Product', 'Brand' };

    public class ContextException extends Exception {}

    /** Before insert / update: the type:code key that keeps a code unique within its type. */
    public static void setKeys(List<Knowledge_Import_Context__c> rows) {
        for (Knowledge_Import_Context__c r : rows) {
            r.Type_Code_Key__c = (r.Context_Type__c + ':' + (r.Code__c == null ? '' : r.Code__c.trim())).toUpperCase().left(81);
        }
    }

    /**
     * The catalogue: the 5 types in order, each with its label, its definition (the help text of
     * its item field) and its active values ({ code, name, definition }).
     */
    public static List<Map<String, Object>> catalogue() {
        Map<String, List<Map<String, Object>>> valuesByType = new Map<String, List<Map<String, Object>>>();
        for (Knowledge_Import_Context__c c : [
            SELECT Context_Type__c, Code__c, Name, Definition__c FROM Knowledge_Import_Context__c
            WHERE Active__c = true WITH USER_MODE ORDER BY Sort_Order__c NULLS LAST, Name
        ]) {
            if (!valuesByType.containsKey(c.Context_Type__c)) valuesByType.put(c.Context_Type__c, new List<Map<String, Object>>());
            valuesByType.get(c.Context_Type__c).add(new Map<String, Object>{ 'code' => c.Code__c, 'name' => c.Name, 'definition' => c.Definition__c });
        }
        Map<String, String> labels = new Map<String, String>();
        for (Schema.PicklistEntry e : Knowledge_Import_Context__c.Context_Type__c.getDescribe().getPicklistValues()) labels.put(e.getValue(), e.getLabel());
        Map<String, Schema.SObjectField> itemFields = Schema.SObjectType.Knowledge_Import_Item__c.fields.getMap();
        List<Map<String, Object>> out = new List<Map<String, Object>>();
        for (String typeName : TYPE_ORDER) {
            String field = FIELD_BY_TYPE.get(typeName);
            out.add(new Map<String, Object>{
                'type' => typeName,
                'label' => labels.containsKey(typeName) ? labels.get(typeName) : typeName,
                'field' => field,
                'definition' => itemFields.get(field).getDescribe().getInlineHelpText(),
                'values' => valuesByType.containsKey(typeName) ? valuesByType.get(typeName) : new List<Map<String, Object>>()
            });
        }
        return out;
    }

    /**
     * The item field values for codes by type ({ "Country": ["FR","UK"] }): codes checked against
     * the active values of the catalogue, de-duplicated, in catalogue order, joined with ;. Every
     * type is returned (a type left out is blank). An unknown type or code throws, naming them.
     */
    public static Map<String, String> encode(Map<String, Object> codesByType, List<Map<String, Object>> catalogue) {
        Map<String, String> out = new Map<String, String>();
        Map<String, Map<String, Object>> byType = new Map<String, Map<String, Object>>();
        for (Map<String, Object> t : catalogue) {
            byType.put(((String) t.get('type')).toLowerCase(), t);
            out.put((String) t.get('field'), null);
        }
        if (codesByType == null) return out;
        for (String rawType : codesByType.keySet()) {
            Map<String, Object> t = byType.get(rawType == null ? '' : rawType.trim().toLowerCase());
            if (t == null) throw new ContextException('Unknown context type: ' + rawType + '. Use one of ' + String.join(TYPE_ORDER, ', ') + '.');
            Set<String> wanted = new Set<String>();
            Object raw = codesByType.get(rawType);
            List<Object> codes = new List<Object>();
            if (raw instanceof List<Object>) codes = (List<Object>) raw;
            else if (raw != null) codes.addAll((List<Object>) String.valueOf(raw).split(';'));
            for (Object c : codes) {
                if (c != null && String.isNotBlank(String.valueOf(c))) wanted.add(String.valueOf(c).trim().toUpperCase());
            }
            List<String> ordered = new List<String>();
            List<String> known = new List<String>();
            for (Object v : (List<Object>) t.get('values')) {
                String code = (String) ((Map<String, Object>) v).get('code');
                known.add(code);
                if (wanted.remove(code.toUpperCase())) ordered.add(code);
            }
            if (!wanted.isEmpty()) {
                throw new ContextException('Unknown ' + t.get('label') + ' code(s): ' + String.join(new List<String>(wanted), ', ')
                    + (known.isEmpty() ? '. No active ' + t.get('label') + ' value exists.' : '. Allowed: ' + String.join(known, ', ') + '.'));
            }
            String joined = String.join(ordered, ';');
            if (joined.length() > 255) throw new ContextException('Too many ' + t.get('label') + ' codes for one element.');
            out.put((String) t.get('field'), String.isBlank(joined) ? null : joined);
        }
        return out;
    }

    /** The item page component: the catalogue, the selected codes by type, and whether it can be edited. */
    @AuraEnabled
    public static Map<String, Object> getState(Id itemId) {
        KnowledgeImportUtil.requireAdmin();
        Knowledge_Import_Item__c item = item(itemId);
        Map<String, Object> selected = new Map<String, Object>();
        for (String typeName : TYPE_ORDER) {
            String v = (String) item.get(FIELD_BY_TYPE.get(typeName));
            selected.put(typeName, String.isBlank(v) ? new List<String>() : v.split(';'));
        }
        return new Map<String, Object>{
            'types' => catalogue(),
            'selected' => selected,
            'readOnly' => item.Status__c == KnowledgeImportArticle.PROCESSED,
            'isKnowledge' => true
        };
    }

    /** Saves the codes chosen on the item page ({ type: [codes] }); a Processed item is read-only. */
    @AuraEnabled
    public static void save(Id itemId, String codesJson) {
        KnowledgeImportUtil.requireAdmin();
        Knowledge_Import_Item__c item = item(itemId);
        if (item.Status__c == KnowledgeImportArticle.PROCESSED) throw KnowledgeImportUtil.uiError('This element is processed: it is read-only.');
        try {
            Map<String, String> fields = encode((Map<String, Object>) JSON.deserializeUntyped(String.isBlank(codesJson) ? '{}' : codesJson), catalogue());
            Knowledge_Import_Item__c upd = new Knowledge_Import_Item__c(Id = itemId);
            for (String f : fields.keySet()) upd.put(f, fields.get(f));
            Database.update(upd, AccessLevel.USER_MODE);
        } catch (Exception e) {
            throw KnowledgeImportUtil.uiError(e);
        }
    }

    private static Knowledge_Import_Item__c item(Id itemId) {
        List<Knowledge_Import_Item__c> rows = [
            SELECT Id, Status__c, Context_1__c, Context_2__c, Context_3__c, Context_4__c, Context_5__c
            FROM Knowledge_Import_Item__c WHERE Id = :itemId WITH USER_MODE
        ];
        if (rows.isEmpty()) throw KnowledgeImportUtil.uiError('This element no longer exists.');
        return rows[0];
    }
}
