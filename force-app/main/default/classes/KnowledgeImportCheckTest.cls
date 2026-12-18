@IsTest
private class KnowledgeImportCheckTest {
    /** A fake article object: tests can't rely on Knowledge being enabled. */
    private static KnowledgeImportArticle.Info fakeInfo() {
        KnowledgeImportArticle.Info info = new KnowledgeImportArticle.Info();
        info.objectApiName = 'Knowledge__kav';
        info.objectLabel = 'Knowledge';
        info.languages.add(new Map<String, Object>{ 'label' => 'English', 'value' => 'en_US' });
        info.defaultLanguage = 'en_US';
        return info;
    }

    /** Two candidate articles (any Ids: the search is replaced). */
    private static void useCandidates() {
        KnowledgeImportCheck.testCandidates = new List<KnowledgeImportCheck.Candidate>{
            new KnowledgeImportCheck.Candidate(UserInfo.getUserId(), 'Return policy', '000001024', 'Online', 'Returns are free within 30 days.'),
            new KnowledgeImportCheck.Candidate(UserInfo.getOrganizationId(), 'Shipping methods', '000001018', 'Online', 'Standard and express delivery.')
        };
    }

    private static Knowledge_Import__c importWith(List<String> statuses) {
        Knowledge_Import__c imp = new Knowledge_Import__c(File_Name__c = 'guide.pdf', Quality_Review__c = '<p><strong>Result:</strong> Passed</p>');
        insert imp;
        List<Knowledge_Import_Item__c> items = new List<Knowledge_Import_Item__c>();
        Integer n = 0;
        for (String s : statuses) {
            items.add(new Knowledge_Import_Item__c(
                Knowledge_Import__c = imp.Id,
                Element_Name__c = 'Returns and refunds ' + (n++),
                Status__c = s,
                Summary__c = '<p>Returns are free within 30 days.</p>',
                Description__c = '<p>Print the label in the back office.</p>',
                Typical_Question__c = 'How do I return an item?\nCan I get a refund?\nWho pays the label?'
            ));
        }
        insert items;
        return imp;
    }

    private static List<Knowledge_Import_Item__c> knowledgeItems(Id importId) {
        return [
            SELECT Id, Status__c, Knowledge_Review__c FROM Knowledge_Import_Item__c
            WHERE Knowledge_Import__c = :importId ORDER BY Element_Name__c
        ];
    }

    @IsTest
    static void duplicateIsMarkedAndLinkedAndSummarised() {
        System.runAs(KnowledgeImportTestUsers.admin()) {
            KnowledgeImportArticle.testInfo = fakeInfo();
            useCandidates();
            KnowledgeImportCheck.testResponse = '```json\n{"verdict":"duplicate","articles":[{"ref":"A1","coverage":"full","note":"Same 30-day rule"}],'
                + '"missing":[],"differences":[],"summary":"The return policy article holds it all."}\n```';
            Knowledge_Import__c imp = importWith(new List<String>{ 'New', 'Processed', 'Cancelled' });

            Map<String, Object> started = KnowledgeImportCheck.start(imp.Id);
            List<Object> toCheck = (List<Object>) started.get('items');
            Assert.areEqual(1, toCheck.size(), 'Processed and Cancelled elements are left out');
            Assert.areEqual('Knowledge', started.get('objectLabel'));

            Id itemId = (Id) ((Map<String, Object>) toCheck[0]).get('id');
            Test.startTest();
            Map<String, Object> res = KnowledgeImportCheck.checkItem(itemId);
            Map<String, Object> counts = KnowledgeImportCheck.finish(imp.Id);
            Test.stopTest();

            Assert.areEqual('duplicate', res.get('verdict'));
            Assert.areEqual(KnowledgeImportCheck.DUPLICATE, res.get('status'));
            List<Object> links = (List<Object>) res.get('articles');
            Assert.areEqual(1, links.size());
            Assert.areEqual('/lightning/r/Knowledge__kav/' + UserInfo.getUserId() + '/view', ((Map<String, Object>) links[0]).get('url'));

            Knowledge_Import_Item__c after = [SELECT Status__c, Knowledge_Review__c FROM Knowledge_Import_Item__c WHERE Id = :itemId];
            Assert.areEqual(KnowledgeImportCheck.DUPLICATE, after.Status__c);
            Assert.isTrue(after.Knowledge_Review__c.contains('Return policy'), 'the review links the article');
            Assert.isTrue(after.Knowledge_Review__c.contains(UserInfo.getUserId()));
            Assert.isFalse(after.Knowledge_Review__c.contains('Shipping methods'), 'an article that does not match is not listed');

            Assert.areEqual(1, counts.get('checked'));
            Assert.areEqual(1, counts.get('duplicates'));
            String review = [SELECT Quality_Review__c FROM Knowledge_Import__c WHERE Id = :imp.Id].Quality_Review__c;
            Assert.isTrue(review.startsWith('<p><strong>Result:</strong> Passed</p>'), 'the quality review is kept');
            Assert.isTrue(review.contains('Duplicates'));
        }
    }

    @IsTest
    static void missingInfoIsListedOnTheItemAndInTheImportSection() {
        System.runAs(KnowledgeImportTestUsers.admin()) {
            KnowledgeImportArticle.testInfo = fakeInfo();
            useCandidates();
            KnowledgeImportCheck.testResponse = '{"verdict":"duplicate","articles":[{"ref":"A1","coverage":"partial","note":"30-day rule"},{"ref":"A9"}],'
                + '"missing":["The advisor prints the label in the back office."],'
                + '"differences":["Element: 30 days / Article [A1]: 14 days"],"summary":"Part of it is missing."}';
            Knowledge_Import__c imp = importWith(new List<String>{ 'New' });
            Id itemId = knowledgeItems(imp.Id)[0].Id;

            Test.startTest();
            Map<String, Object> res = KnowledgeImportCheck.checkItem(itemId);
            KnowledgeImportCheck.finish(imp.Id);
            KnowledgeImportCheck.finish(imp.Id); // a second run replaces the section
            Test.stopTest();

            Assert.areEqual('missing', res.get('verdict'), 'missing facts make the verdict missing whatever the prompt said');
            Assert.areEqual(1, res.get('missing'));
            Assert.areEqual(1, ((List<Object>) res.get('articles')).size(), 'an unknown reference is ignored');
            Knowledge_Import_Item__c after = [SELECT Status__c, Knowledge_Review__c FROM Knowledge_Import_Item__c WHERE Id = :itemId];
            Assert.areEqual(KnowledgeImportCheck.MISSING, after.Status__c);
            Assert.isTrue(after.Knowledge_Review__c.contains('prints the label'));
            Assert.isTrue(after.Knowledge_Review__c.contains('14 days'));
            Assert.isFalse(after.Knowledge_Review__c.contains('[A1]'), 'references become titles');

            String review = [SELECT Quality_Review__c FROM Knowledge_Import__c WHERE Id = :imp.Id].Quality_Review__c;
            Assert.areEqual(1, review.countMatches(KnowledgeImportCheck.SECTION_START), 'one section only');
            Assert.isTrue(review.contains('Missing info in Knowledge'));
            Assert.isTrue(review.contains('prints the label'), 'the missing facts are in the import section');
        }
    }

    @IsTest
    static void noArticleFoundKeepsTheStatus() {
        System.runAs(KnowledgeImportTestUsers.admin()) {
            KnowledgeImportArticle.testInfo = fakeInfo();
            KnowledgeImportCheck.testCandidates = new List<KnowledgeImportCheck.Candidate>();
            Knowledge_Import__c imp = importWith(new List<String>{ 'New', 'Need update' });
            List<Knowledge_Import_Item__c> items = knowledgeItems(imp.Id);

            Test.startTest();
            Map<String, Object> first = KnowledgeImportCheck.checkItem(items[0].Id);
            Map<String, Object> second = KnowledgeImportCheck.checkItem(items[1].Id);
            Map<String, Object> counts = KnowledgeImportCheck.finish(imp.Id);
            Test.stopTest();

            Assert.areEqual('new', first.get('verdict'));
            Assert.areEqual('New', first.get('status'), 'New is kept');
            Assert.areEqual('Need update', second.get('status'), 'Need update is kept');
            Assert.areEqual(2, counts.get('notFound'));
            Assert.isTrue(knowledgeItems(imp.Id)[0].Knowledge_Review__c.contains('Not found in Knowledge'));
        }
    }

    @IsTest
    static void closedElementsAreRefused() {
        System.runAs(KnowledgeImportTestUsers.admin()) {
            KnowledgeImportArticle.testInfo = fakeInfo();
            Knowledge_Import__c imp = importWith(new List<String>{ 'Processed', KnowledgeImportCheck.DUPLICATE, KnowledgeImportCheck.MISSING, 'New' });
            List<Id> refused = new List<Id>();
            for (Knowledge_Import_Item__c i : knowledgeItems(imp.Id)) if (i.Status__c != 'New') refused.add(i.Id);
            Assert.areEqual(3, refused.size());
            List<Object> listed = (List<Object>) KnowledgeImportCheck.start(imp.Id).get('items');
            Assert.areEqual(1, listed.size(), 'only the New element is listed');
            for (Id itemId : refused) {
                try {
                    KnowledgeImportCheck.checkItem(itemId);
                    Assert.fail('the element should be refused');
                } catch (AuraHandledException e) {
                    Assert.isTrue(e.getMessage().contains('Only elements with status New or Need update'));
                }
            }
        }
    }

    @IsTest
    static void anUnreadableAnswerIsAnError() {
        System.runAs(KnowledgeImportTestUsers.admin()) {
            KnowledgeImportArticle.testInfo = fakeInfo();
            useCandidates();
            KnowledgeImportCheck.testResponse = 'Sorry, I cannot help.';
            Knowledge_Import__c imp = importWith(new List<String>{ 'New' });
            Id itemId = knowledgeItems(imp.Id)[0].Id;
            try {
                KnowledgeImportCheck.checkItem(itemId);
                Assert.fail('an unreadable answer should fail');
            } catch (AuraHandledException e) {
                Assert.isNotNull(e.getMessage());
            }
            Assert.areEqual('New', knowledgeItems(imp.Id)[0].Status__c, 'nothing is saved');
        }
    }

    @IsTest
    static void searchTermsKeepTheMeaningfulWords() {
        Knowledge_Import_Item__c i = new Knowledge_Import_Item__c(
            Element_Name__c = 'Returns: labels & refunds (UK)',
            Typical_Question__c = 'What is the return window?\nWho pays?\nIgnored third question about parcels'
        );
        String terms = KnowledgeImportCheck.searchTerms(i);
        Assert.areEqual('returns OR labels OR refunds OR return OR window OR pays', terms);
        Assert.isFalse(terms.contains('parcels'), 'only the first two questions are used');
        Assert.areEqual('', KnowledgeImportCheck.searchTerms(new Knowledge_Import_Item__c(Element_Name__c = 'A to Z')));
    }

    @IsTest
    static void noKnowledgeInTheOrgStopsTheCheck() {
        System.runAs(KnowledgeImportTestUsers.admin()) {
            Knowledge_Import__c imp = importWith(new List<String>{ 'New' });
            if (KnowledgeImportArticle.info() != null) return; // the org has Knowledge: nothing to test
            try {
                KnowledgeImportCheck.start(imp.Id);
                Assert.fail('start should fail without Knowledge');
            } catch (AuraHandledException e) {
                Assert.isTrue(e.getMessage().contains('Knowledge'));
            }
        }
    }

    @IsTest
    static void theRealSearchRunsOnTheOrgArticleObject() {
        // As the running user: the test admin user may have no access to the article object.
        KnowledgeImportArticle.Info info = KnowledgeImportArticle.info();
        if (info == null) return; // no Knowledge visible in this org: the search can't run
        Knowledge_Import_Item__c i = new Knowledge_Import_Item__c(Element_Name__c = 'Returns and refunds', Typical_Question__c = 'How do I return an item?');
        Test.setFixedSearchResults(new List<Id>());
        Assert.areEqual(0, KnowledgeImportCheck.candidates(i, info).size(), 'a search with no hit gives no candidate');
        Assert.areEqual(0, KnowledgeImportCheck.candidates(new Knowledge_Import_Item__c(Element_Name__c = 'A'), info).size(), 'no word, no search');
    }
}
