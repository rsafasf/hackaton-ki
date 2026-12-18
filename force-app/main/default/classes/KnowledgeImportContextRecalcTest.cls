@IsTest
private class KnowledgeImportContextRecalcTest {
    private static void seed() {
        insert new List<Knowledge_Import_Context__c>{
            new Knowledge_Import_Context__c(Context_Type__c = 'Country', Name = 'France', Code__c = 'FR', Sort_Order__c = 1, Definition__c = 'Orders delivered in France'),
            new Knowledge_Import_Context__c(Context_Type__c = 'Country', Name = 'United Kingdom', Code__c = 'UK', Sort_Order__c = 2),
            new Knowledge_Import_Context__c(Context_Type__c = 'Channel', Name = 'Online', Code__c = 'ONLINE', Sort_Order__c = 1, Definition__c = 'Orders on the website')
        };
    }

    private static Knowledge_Import__c importWith(List<String> statuses) {
        Knowledge_Import__c imp = new Knowledge_Import__c(File_Name__c = 'guide.pdf');
        insert imp;
        List<Knowledge_Import_Item__c> items = new List<Knowledge_Import_Item__c>();
        Integer n = 0;
        for (String s : statuses) {
            items.add(new Knowledge_Import_Item__c(
                Knowledge_Import__c = imp.Id, Element_Name__c = 'Returns ' + (n++), Status__c = s,
                Summary__c = '<p>Returns are free within 30 days in France.</p>', Context_1__c = 'UK',
                Typical_Question__c = 'How do I return an item?', Source_Location__c = 'slide 4'
            ));
        }
        insert items;
        return imp;
    }

    @IsTest
    static void recalculatesSavesAndReportsChanges() {
        System.runAs(KnowledgeImportTestUsers.admin()) {
            seed();
            Knowledge_Import__c imp = importWith(new List<String>{ 'New', 'Processed', 'Cancelled' });
            Map<String, Object> started = KnowledgeImportContextRecalc.start(imp.Id);
            List<Object> items = (List<Object>) started.get('items');
            Assert.areEqual(1, items.size(), 'Processed and Cancelled elements are left out');
            Assert.areEqual(2, ((List<Object>) started.get('types')).size(), 'only types with active values');

            Id itemId = (Id) ((Map<String, Object>) items[0]).get('id');
            KnowledgeImportContextRecalc.testResponse = '```json\n{"contexts":{"country":["fr","XX"],"Channel":["ONLINE"],"Planet":["X"]}}\n```';
            Test.startTest();
            Map<String, Object> res = KnowledgeImportContextRecalc.recalcItem(itemId);
            Test.stopTest();

            Assert.isTrue((Boolean) res.get('changed'));
            List<Object> changes = (List<Object>) res.get('changes');
            Assert.areEqual(2, changes.size());
            Map<String, Object> country = (Map<String, Object>) changes[0];
            Assert.areEqual('UK', country.get('before'));
            Assert.areEqual('FR', country.get('after'), 'an unknown code is dropped');
            Assert.areEqual('all', ((Map<String, Object>) changes[1]).get('before'));

            Knowledge_Import_Item__c after = [SELECT Context_1__c, Context_2__c, Context_3__c FROM Knowledge_Import_Item__c WHERE Id = :itemId];
            Assert.areEqual('FR', after.Context_1__c);
            Assert.areEqual('ONLINE', after.Context_2__c);
            Assert.isNull(after.Context_3__c);
        }
    }

    @IsTest
    static void unchangedWhenTheSameCodesComeBack() {
        System.runAs(KnowledgeImportTestUsers.admin()) {
            seed();
            Knowledge_Import__c imp = importWith(new List<String>{ 'New' });
            Id itemId = [SELECT Id FROM Knowledge_Import_Item__c WHERE Knowledge_Import__c = :imp.Id].Id;
            KnowledgeImportContextRecalc.testResponse = '{"contexts":{"Country":["UK"]}}';
            Map<String, Object> res = KnowledgeImportContextRecalc.recalcItem(itemId);
            Assert.isFalse((Boolean) res.get('changed'));
        }
    }

    @IsTest
    static void refusesClosedItemsBadAnswersAndMissingValues() {
        System.runAs(KnowledgeImportTestUsers.admin()) {
            Knowledge_Import__c imp = importWith(new List<String>{ 'New', 'Cancelled' });
            List<Knowledge_Import_Item__c> rows = [SELECT Id, Status__c FROM Knowledge_Import_Item__c WHERE Knowledge_Import__c = :imp.Id ORDER BY Element_Name__c];
            try {
                KnowledgeImportContextRecalc.recalcItem(rows[0].Id);
                Assert.fail('no active value');
            } catch (AuraHandledException e) {
                Assert.isTrue(e.getMessage().contains('No active context value'), e.getMessage());
            }
            seed();
            try {
                KnowledgeImportContextRecalc.recalcItem(rows[1].Id);
                Assert.fail('a cancelled element is refused');
            } catch (AuraHandledException e) {
                Assert.isTrue(e.getMessage().contains('cancelled'), e.getMessage());
            }
            KnowledgeImportContextRecalc.testResponse = 'not json';
            try {
                KnowledgeImportContextRecalc.recalcItem(rows[0].Id);
                Assert.fail('an unreadable answer is refused');
            } catch (AuraHandledException e) {
                Assert.isTrue(e.getMessage().contains('unreadable'), e.getMessage());
            }
        }
    }

    @IsTest
    static void catalogueTextListsTypesWithValuesOnly() {
        System.runAs(KnowledgeImportTestUsers.admin()) {
            seed();
            String text = KnowledgeImportContextRecalc.catalogueText(KnowledgeImportContexts.catalogue());
            Assert.isTrue(text.contains('## Country'));
            Assert.isTrue(text.contains('- FR = France: Orders delivered in France'));
            Assert.isTrue(text.contains('- UK = United Kingdom'));
            Assert.isFalse(text.contains('## Brand'), 'a type without values is left out');
        }
    }

    @IsTest
    static void nonAdminIsRefused() {
        System.runAs(KnowledgeImportTestUsers.withPermissionSets('kirc', new List<String>())) {
            try {
                KnowledgeImportContextRecalc.start(UserInfo.getUserId());
                Assert.fail('admins only');
            } catch (AuraHandledException e) {
                Assert.areEqual(KnowledgeImportUtil.ADMIN_ONLY, e.getMessage());
            }
        }
    }
}
