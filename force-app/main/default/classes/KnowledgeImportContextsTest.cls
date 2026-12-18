@IsTest
private class KnowledgeImportContextsTest {
    private static void seed() {
        insert new List<Knowledge_Import_Context__c>{
            new Knowledge_Import_Context__c(Context_Type__c = 'Country', Name = 'France', Code__c = 'FR', Sort_Order__c = 1, Definition__c = 'Orders delivered in France'),
            new Knowledge_Import_Context__c(Context_Type__c = 'Country', Name = 'United Kingdom', Code__c = 'UK', Sort_Order__c = 2),
            new Knowledge_Import_Context__c(Context_Type__c = 'Country', Name = 'Germany', Code__c = 'DE', Sort_Order__c = 3, Active__c = false),
            new Knowledge_Import_Context__c(Context_Type__c = 'Channel', Name = 'Online', Code__c = 'ONLINE', Sort_Order__c = 1)
        };
    }

    private static Knowledge_Import_Item__c item() {
        Knowledge_Import__c imp = new Knowledge_Import__c(File_Name__c = 'guide.pdf');
        insert imp;
        Knowledge_Import_Item__c i = new Knowledge_Import_Item__c(Knowledge_Import__c = imp.Id, Element_Name__c = 'Return window');
        insert i;
        return i;
    }

    @IsTest
    static void catalogueListsTheFiveTypesWithTheirActiveValues() {
        System.runAs(KnowledgeImportTestUsers.admin()) {
            seed();
            List<Map<String, Object>> cat = KnowledgeImportContexts.catalogue();
            Assert.areEqual(5, cat.size());
            Assert.areEqual('Country', cat[0].get('type'));
            Assert.areEqual('Context_1__c', cat[0].get('field'));
            Assert.areEqual('Brand', cat[4].get('type'));
            List<Object> countries = (List<Object>) cat[0].get('values');
            Assert.areEqual(2, countries.size(), 'inactive values are left out');
            Assert.areEqual('FR', ((Map<String, Object>) countries[0]).get('code'));
            Assert.isNotNull(cat[0].get('definition'), 'the type definition is the help text of its item field');
        }
    }

    @IsTest
    static void encodeOrdersValidatesAndJoins() {
        System.runAs(KnowledgeImportTestUsers.admin()) {
            seed();
            List<Map<String, Object>> cat = KnowledgeImportContexts.catalogue();
            Map<String, String> f = KnowledgeImportContexts.encode(new Map<String, Object>{
                'country' => new List<Object>{ 'uk', 'FR', 'FR' }, 'Channel' => 'ONLINE'
            }, cat);
            Assert.areEqual('FR;UK', f.get('Context_1__c'), 'catalogue order, de-duplicated, case-insensitive');
            Assert.areEqual('ONLINE', f.get('Context_2__c'));
            Assert.isTrue(f.containsKey('Context_5__c'));
            Assert.isNull(f.get('Context_5__c'));
            try {
                KnowledgeImportContexts.encode(new Map<String, Object>{ 'Country' => new List<Object>{ 'DE' } }, cat);
                Assert.fail('an inactive code is refused');
            } catch (KnowledgeImportContexts.ContextException e) {
                Assert.isTrue(e.getMessage().contains('DE') && e.getMessage().contains('Allowed: FR, UK'), e.getMessage());
            }
            try {
                KnowledgeImportContexts.encode(new Map<String, Object>{ 'Planet' => new List<Object>{ 'X' } }, cat);
                Assert.fail('an unknown type is refused');
            } catch (KnowledgeImportContexts.ContextException e) {
                Assert.isTrue(e.getMessage().startsWith('Unknown context type'), e.getMessage());
            }
            try {
                KnowledgeImportContexts.encode(new Map<String, Object>{ 'Brand' => new List<Object>{ 'X' } }, cat);
                Assert.fail('a type with no value refuses codes');
            } catch (KnowledgeImportContexts.ContextException e) {
                Assert.isTrue(e.getMessage().contains('No active Brand value'), e.getMessage());
            }
        }
    }

    @IsTest
    static void aCodeIsUniqueWithinItsType() {
        System.runAs(KnowledgeImportTestUsers.admin()) {
            seed();
            insert new Knowledge_Import_Context__c(Context_Type__c = 'Channel', Name = 'France channel', Code__c = 'FR');
            try {
                insert new Knowledge_Import_Context__c(Context_Type__c = 'Country', Name = 'France again', Code__c = 'fr');
                Assert.fail('the same code twice in one type is refused');
            } catch (DmlException e) {
                Assert.areEqual(StatusCode.DUPLICATE_VALUE, e.getDmlType(0));
            }
            try {
                insert new Knowledge_Import_Context__c(Context_Type__c = 'Country', Name = 'Bad', Code__c = 'F;R');
                Assert.fail('a code with ; is refused');
            } catch (DmlException e) {
                Assert.isTrue(e.getMessage().contains('letters, digits'), e.getMessage());
            }
        }
    }

    @IsTest
    static void thePageReadsAndSavesTheContexts() {
        System.runAs(KnowledgeImportTestUsers.admin()) {
            seed();
            Knowledge_Import_Item__c i = item();
            Map<String, Object> state = KnowledgeImportContexts.getState(i.Id);
            Assert.isTrue((Boolean) state.get('isKnowledge'));
            Assert.isFalse((Boolean) state.get('readOnly'));
            KnowledgeImportContexts.save(i.Id, '{"Country":["UK","FR"],"Channel":[]}');
            Knowledge_Import_Item__c r = [SELECT Context_1__c, Context_2__c FROM Knowledge_Import_Item__c WHERE Id = :i.Id];
            Assert.areEqual('FR;UK', r.Context_1__c);
            Assert.isNull(r.Context_2__c);
            Map<String, Object> selected = (Map<String, Object>) KnowledgeImportContexts.getState(i.Id).get('selected');
            Assert.areEqual(new List<String>{ 'FR', 'UK' }, selected.get('Country'));
            try {
                KnowledgeImportContexts.save(i.Id, '{"Country":["XX"]}');
                Assert.fail('an unknown code is refused');
            } catch (AuraHandledException e) {
                Assert.isTrue(e.getMessage().contains('XX'), e.getMessage());
            }
        }
    }

    @IsTest
    static void processedItemsAreReadOnly() {
        System.runAs(KnowledgeImportTestUsers.admin()) {
            seed();
            Knowledge_Import_Item__c k = item();
            update new Knowledge_Import_Item__c(Id = k.Id, Status__c = 'Processed');
            Assert.isTrue((Boolean) KnowledgeImportContexts.getState(k.Id).get('readOnly'));
            try {
                KnowledgeImportContexts.save(k.Id, '{"Country":["FR"]}');
                Assert.fail('a processed element is read-only');
            } catch (AuraHandledException e) {
                Assert.isTrue(e.getMessage().contains('read-only'), e.getMessage());
            }
        }
    }

    @IsTest
    static void onlyAdmins() {
        User u = KnowledgeImportTestUsers.standard();
        Id itemId;
        System.runAs(KnowledgeImportTestUsers.admin()) {
            itemId = item().Id;
        }
        System.runAs(u) {
            try {
                KnowledgeImportContexts.getState(itemId);
                Assert.fail('non-admins are refused');
            } catch (AuraHandledException e) {
                Assert.areEqual(KnowledgeImportUtil.ADMIN_ONLY, e.getMessage());
            }
        }
    }
}
