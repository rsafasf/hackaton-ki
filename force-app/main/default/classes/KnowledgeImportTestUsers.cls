/**
 * Test users for the Knowledge Import tests: a standard user with given permission sets.
 * FederationIdentifier is set because some orgs require it with a validation rule on User.
 */
@IsTest
public class KnowledgeImportTestUsers {
    public static User withPermissionSets(String alias, List<String> permissionSetNames) {
        User u;
        // Setup objects (User, PermissionSetAssignment) in their own context: no mixed DML.
        System.runAs(new User(Id = UserInfo.getUserId())) {
            String unique = alias + System.currentTimeMillis() + Crypto.getRandomInteger();
            u = new User(
                Username = unique + '@example.com', FederationIdentifier = unique + '@example.com',
                LastName = alias, Email = alias + '@example.com', Alias = alias.left(8),
                TimeZoneSidKey = 'Europe/Paris', LocaleSidKey = 'en_US', EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US', ProfileId = standardProfileId()
            );
            insert u;
            List<PermissionSetAssignment> assignments = new List<PermissionSetAssignment>();
            for (PermissionSet ps : [SELECT Id FROM PermissionSet WHERE Name IN :permissionSetNames]) {
                assignments.add(new PermissionSetAssignment(AssigneeId = u.Id, PermissionSetId = ps.Id));
            }
            insert assignments;
        }
        return u;
    }

    /**
     * The standard user profile. Its name follows the org's language, so the known names are tried
     * in order, then Minimum Access.
     */
    public static Id standardProfileId() {
        List<String> names = new List<String>{ 'Standard User', 'Utilisateur standard', 'Standardbenutzer', 'Utente standard', 'Usuario estándar', 'Minimum Access - Salesforce' };
        Map<String, Id> byName = new Map<String, Id>();
        for (Profile p : [SELECT Id, Name FROM Profile WHERE Name IN :names]) byName.put(p.Name, p.Id);
        for (String n : names) {
            if (byName.containsKey(n)) return byName.get(n);
        }
        return [SELECT Id FROM Profile WHERE UserType = 'Standard' LIMIT 1].Id;
    }

    /** A Knowledge Import Admin. */
    public static User admin() {
        return withPermissionSets('kiadmin', new List<String>{ 'Knowledge_Import_Admin' });
    }

    /** A user without the Knowledge Import Admin permission set. */
    public static User standard() {
        return withPermissionSets('kiuser', new List<String>());
    }
}
