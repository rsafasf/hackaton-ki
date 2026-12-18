@IsTest
private class KnowledgeImportArticleTest {
    /** A fake article object: tests can't rely on Knowledge being enabled or on a Knowledge user. */
    private static KnowledgeImportArticle.Info fakeInfo() {
        KnowledgeImportArticle.Info info = new KnowledgeImportArticle.Info();
        info.objectApiName = 'Knowledge__kav';
        info.objectLabel = 'Knowledge';
        info.targets.put('Title', new KnowledgeImportArticle.Target('Title', 'Title', false, 255));
        info.targets.put('Summary', new KnowledgeImportArticle.Target('Summary', 'Summary', false, 40));
        info.targets.put('Answer__c', new KnowledgeImportArticle.Target('Answer__c', 'Answer', true, 32768));
        info.targets.put('Question__c', new KnowledgeImportArticle.Target('Question__c', 'Question', false, 1000));
        info.recordTypes.add(new Map<String, Object>{ 'label' => 'FAQ', 'value' => 'FAQ' });
        info.recordTypeIds.put('FAQ', null);
        info.languages.add(new Map<String, Object>{ 'label' => 'English', 'value' => 'en_US' });
        info.languages.add(new Map<String, Object>{ 'label' => 'French', 'value' => 'fr' });
        info.defaultLanguage = 'en_US';
        return info;
    }

    private static Knowledge_Import_Item__c item(String status) {
        Knowledge_Import__c imp = new Knowledge_Import__c(File_Name__c = 'guide.pdf');
        insert imp;
        Knowledge_Import_Item__c i = new Knowledge_Import_Item__c(
            Knowledge_Import__c = imp.Id,
            Element_Name__c = 'Returns & refunds',
            Status__c = status,
            Typical_Question__c = 'How do I return an item?\nCan I get a refund?',
            Description__c = '<p>Check the order.</p><ul><li>Print the label</li></ul>',
            Customer_Facing_Content__c = 'You have 30 days to return an item.',
            Summary__c = '<p>Returns are free within 30 days of delivery.</p>'
        );
        insert i;
        return i;
    }

    private static void useMapping(String json) {
        KnowledgeImportSetup.testSetup = new Knowledge_Import_Setup__mdt(DeveloperName = 'Default', Article_Mapping__c = json);
    }

    private static final String MAPPING = '{"recordType":"FAQ","language":"fr","fields":['
        + '{"source":"Element_Name__c","target":"Title"},'
        + '{"source":"Summary__c","target":"Summary"},'
        + '{"source":"Customer_Facing_Content__c","target":"Answer__c"},'
        + '{"source":"Description__c","target":"Answer__c"},'
        + '{"source":"Typical_Question__c","target":"Question__c"}]}';

    @IsTest
    static void draftArticleTakesTheMappedFieldsAndProcessesTheItem() {
        System.runAs(KnowledgeImportTestUsers.admin()) {
            KnowledgeImportArticle.testInfo = fakeInfo();
            KnowledgeImportArticle.testArticleId = UserInfo.getUserId(); // any Id: the insert is skipped
            useMapping(MAPPING);
            Knowledge_Import_Item__c i = item('New');

            Map<String, Object> loaded = KnowledgeImportArticle.load(i.Id);
            Assert.isNull(loaded.get('blocked'));
            Map<String, Object> preview = (Map<String, Object>) loaded.get('article');
            Assert.areEqual('FAQ', preview.get('recordType'));
            Assert.areEqual('French', preview.get('language'));
            Assert.areEqual('Returns & refunds', preview.get('title'));
            Assert.areEqual(4, ((List<Object>) preview.get('fields')).size());

            Map<String, Object> res = KnowledgeImportArticle.createDraft(i.Id, '  Returns  ');
            Map<String, Object> v = KnowledgeImportArticle.lastValues;
            Assert.areEqual('Returns', v.get('Title'), 'the title typed wins');
            Assert.areEqual('fr', v.get('Language'));
            Assert.isTrue(((String) v.get('UrlName')).startsWith('Returns-'));
            Assert.areEqual(40, ((String) v.get('Summary')).length(), 'plain text, cut to the field length');
            Assert.isFalse(((String) v.get('Summary')).contains('<p>'));
            Assert.areEqual('<p>You have 30 days to return an item.</p><p>Check the order.</p><ul><li>Print the label</li></ul>', v.get('Answer__c'),
                'a rich field joins the rows, plain text turned into HTML');
            Assert.areEqual('How do I return an item?\nCan I get a refund?', v.get('Question__c'));

            Knowledge_Import_Item__c after = [SELECT Status__c, Article_Object__c, Article_Id__c, Article_Title__c FROM Knowledge_Import_Item__c WHERE Id = :i.Id];
            Assert.areEqual('Processed', after.Status__c);
            Assert.areEqual('Knowledge__kav', after.Article_Object__c);
            Assert.areEqual(String.valueOf(res.get('recordId')), after.Article_Id__c);
            Assert.areEqual('Returns', after.Article_Title__c);
            try {
                KnowledgeImportArticle.createDraft(i.Id, null);
                Assert.fail('a processed element is not created twice');
            } catch (AuraHandledException e) {
                Assert.isTrue(e.getMessage().startsWith('This element is already processed'), e.getMessage());
            }
        }
    }

    @IsTest
    static void defaultMappingUsesNameAndSummary() {
        System.runAs(KnowledgeImportTestUsers.admin()) {
            KnowledgeImportArticle.testInfo = fakeInfo();
            KnowledgeImportArticle.testArticleId = UserInfo.getUserId();
            useMapping(null);
            Knowledge_Import_Item__c i = item('New');
            KnowledgeImportArticle.createDraft(i.Id, null);
            Map<String, Object> v = KnowledgeImportArticle.lastValues;
            Assert.areEqual('Returns & refunds', v.get('Title'));
            Assert.areEqual('en_US', v.get('Language'), 'the org default language');
            Assert.isTrue(String.valueOf(v.get('Summary')).startsWith('Returns are free'));
            Assert.isFalse(v.containsKey('Answer__c'));
        }
    }

    @IsTest
    static void setupReadsAndValidatesTheMapping() {
        System.runAs(KnowledgeImportTestUsers.admin()) {
            KnowledgeImportArticle.testInfo = fakeInfo();
            useMapping(MAPPING);
            Map<String, Object> s = KnowledgeImportArticle.getSetup();
            Assert.isTrue((Boolean) s.get('available'));
            Assert.isTrue((Boolean) s.get('stored'));
            Assert.areEqual(5, ((KnowledgeImportArticle.Mapping) s.get('mapping')).fields.size());
            Assert.areEqual(4, ((List<Object>) s.get('targets')).size());
            Assert.areEqual(KnowledgeImportArticle.SOURCES.size(), ((List<Object>) s.get('sources')).size());

            KnowledgeImportArticle.Info info = fakeInfo();
            Assert.isNull(KnowledgeImportArticle.validate(KnowledgeImportArticle.mappingOf(KnowledgeImportSetup.testSetup), info));
            Assert.isNotNull(KnowledgeImportArticle.validate((KnowledgeImportArticle.Mapping) JSON.deserialize('{"recordType":"Nope","fields":[]}', KnowledgeImportArticle.Mapping.class), info));
            Assert.isNotNull(KnowledgeImportArticle.validate((KnowledgeImportArticle.Mapping) JSON.deserialize('{"language":"xx","fields":[]}', KnowledgeImportArticle.Mapping.class), info));
            Assert.isNotNull(KnowledgeImportArticle.validate((KnowledgeImportArticle.Mapping) JSON.deserialize('{"fields":[{"source":"Element_Name__c","target":"Nope__c"}]}', KnowledgeImportArticle.Mapping.class), info));
            Assert.isNotNull(KnowledgeImportArticle.validate((KnowledgeImportArticle.Mapping) JSON.deserialize('{"fields":[{"source":"Name","target":"Title"}]}', KnowledgeImportArticle.Mapping.class), info));

            try {
                KnowledgeImportArticle.saveSetup('{"fields":[{"source":"Element_Name__c","target":"Nope__c"}]}');
                Assert.fail('an unknown article field is refused');
            } catch (AuraHandledException e) {
                Assert.isTrue(e.getMessage().contains('Nope__c'));
            }
            try {
                KnowledgeImportArticle.saveSetup('{not json');
                Assert.fail('bad JSON is refused');
            } catch (AuraHandledException e) {
                Assert.areEqual('The mapping is not valid JSON.', e.getMessage());
            }
            // A valid mapping is queued as a deployment (not run in tests); the empty rows are dropped.
            Assert.areEqual('TEST', KnowledgeImportArticle.saveSetup('{"fields":[{"source":"Element_Name__c","target":"Title"},{"source":"","target":""}]}'));
        }
    }

    @IsTest
    static void aBadStoredMappingIsShownOnTheAction() {
        System.runAs(KnowledgeImportTestUsers.admin()) {
            KnowledgeImportArticle.testInfo = fakeInfo();
            useMapping('{"fields":[{"source":"Element_Name__c","target":"Gone__c"}]}');
            Knowledge_Import_Item__c i = item('New');
            Map<String, Object> preview = (Map<String, Object>) KnowledgeImportArticle.load(i.Id).get('article');
            Assert.isTrue(String.valueOf(preview.get('error')).contains('Knowledge Import Setup tab'));
            try {
                KnowledgeImportArticle.createDraft(i.Id, null);
                Assert.fail('a bad mapping is refused');
            } catch (AuraHandledException e) {
                Assert.isTrue(e.getMessage().contains('Gone__c'));
            }
            // An unreadable value falls back to the default mapping.
            useMapping('{oops');
            Assert.areEqual(2, KnowledgeImportArticle.mappingOf(KnowledgeImportSetup.testSetup).fields.size());
        }
    }

    @IsTest
    static void closedElementsAndNonAdminsAreRefused() {
        System.runAs(KnowledgeImportTestUsers.admin()) {
            KnowledgeImportArticle.testInfo = fakeInfo();
            for (String status : new List<String>{ 'Duplicate', 'Cancelled' }) {
                Id itemId = item(status).Id;
                Assert.isNotNull(KnowledgeImportArticle.load(itemId).get('blocked'), status);
                try {
                    KnowledgeImportArticle.createDraft(itemId, null);
                    Assert.fail('no article from a ' + status + ' element');
                } catch (AuraHandledException e) {
                    Assert.isTrue(e.getMessage().contains(status == 'Duplicate' ? 'already in Knowledge' : 'cancelled'), e.getMessage());
                }
            }
        }
        System.runAs(KnowledgeImportTestUsers.standard()) {
            try {
                KnowledgeImportArticle.getSetup();
                Assert.fail('non-admins are refused');
            } catch (AuraHandledException e) {
                Assert.areEqual(KnowledgeImportUtil.ADMIN_ONLY, e.getMessage());
            }
        }
    }

    @IsTest
    static void setupRecordIsReadAndSaved() {
        Assert.areEqual('TEST', KnowledgeImportSetup.save(new Map<String, Object>{ 'Article_Mapping__c' => '{}' }));
        Knowledge_Import_Setup__mdt current = KnowledgeImportSetup.current();
        Assert.isTrue(current == null || String.isNotBlank(current.DeveloperName));
    }

    @IsTest
    static void helpers() {
        Assert.isTrue(KnowledgeImportArticle.urlName('Café & Co: 30 days!').startsWith('Caf-Co-30-days-'));
        Assert.isTrue(KnowledgeImportArticle.urlName('***').startsWith('article-'));
        Assert.areNotEqual(KnowledgeImportArticle.urlName('A'), KnowledgeImportArticle.urlName('A'), 'unique');
        // The real org: either an article object or a clear reason.
        KnowledgeImportArticle.Info real = KnowledgeImportArticle.info();
        Assert.isTrue(real == null ? KnowledgeImportArticle.unavailableReason() != null : real.objectApiName.endsWithIgnoreCase('__kav'));
    }
}
