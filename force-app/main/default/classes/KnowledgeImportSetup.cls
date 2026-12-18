/**
 * The Knowledge Import setup: one Knowledge_Import_Setup__mdt record (Default) holds the article
 * mapping (Article_Mapping__c, JSON edited on the Knowledge Import Setup tab).
 * Custom metadata cannot be updated with DML: save() sends the record as a Metadata API deployment
 * that applies a few seconds later; a missing record is created.
 */
public with sharing class KnowledgeImportSetup {
    public static final String DEFAULT_NAME = 'Default';
    public static final List<String> FIELDS = new List<String>{ 'Article_Mapping__c' };

    @TestVisible
    static Knowledge_Import_Setup__mdt testSetup;
    private static Knowledge_Import_Setup__mdt cached;

    /** The setup record in use (Default, else the first one), or null when the org has none. */
    public static Knowledge_Import_Setup__mdt current() {
        if (testSetup != null) return testSetup;
        if (cached == null) {
            List<Knowledge_Import_Setup__mdt> rows = [
                SELECT DeveloperName, MasterLabel, Article_Mapping__c FROM Knowledge_Import_Setup__mdt
                ORDER BY DeveloperName LIMIT 50
            ];
            for (Knowledge_Import_Setup__mdt r : rows) {
                if (r.DeveloperName == DEFAULT_NAME) cached = r;
            }
            if (cached == null && !rows.isEmpty()) cached = rows[0];
        }
        return cached;
    }

    /**
     * Saves changes (field API name => value) on the current record, keeping its other fields; a
     * Default record is created when the org has none. Returns the deployment Id.
     */
    public static String save(Map<String, Object> changes) {
        Knowledge_Import_Setup__mdt base = current();
        Map<String, Object> stored = base == null ? new Map<String, Object>() : base.getPopulatedFieldsAsMap();
        Metadata.CustomMetadata record = new Metadata.CustomMetadata();
        record.fullName = 'Knowledge_Import_Setup.' + (base == null ? DEFAULT_NAME : base.DeveloperName);
        record.label = base == null ? DEFAULT_NAME : base.MasterLabel;
        for (String field : FIELDS) {
            Metadata.CustomMetadataValue v = new Metadata.CustomMetadataValue();
            v.field = field;
            v.value = changes.containsKey(field) ? changes.get(field) : stored.get(field);
            record.values.add(v);
        }
        Metadata.DeployContainer container = new Metadata.DeployContainer();
        container.addMetadata(record);
        if (Test.isRunningTest()) return 'TEST';
        return Metadata.Operations.enqueueDeployment(container, new DeployCallback());
    }

    public class DeployCallback implements Metadata.DeployCallback {
        public void handleResult(Metadata.DeployResult result, Metadata.DeployCallbackContext context) {
            if (result != null && result.status != Metadata.DeployStatus.Succeeded) {
                System.debug(LoggingLevel.ERROR, 'Knowledge Import Setup save failed: ' + result.errorMessage);
            }
        }
    }
}
