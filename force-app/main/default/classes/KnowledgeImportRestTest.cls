@IsTest
private class KnowledgeImportRestTest {
    private static Map<String, Object> call(Object body) {
        RestContext.request = new RestRequest();
        RestContext.request.requestURI = '/services/apexrest/knowledgeimport/v1';
        RestContext.request.httpMethod = 'POST';
        RestContext.request.requestBody = Blob.valueOf(body instanceof String ? (String) body : JSON.serialize(body));
        RestContext.response = new RestResponse();
        KnowledgeImportRest.post();
        Map<String, Object> out = (Map<String, Object>) JSON.deserializeUntyped(RestContext.response.responseBody.toString());
        out.put('status', RestContext.response.statusCode);
        return out;
    }

    private static Map<String, Object> item(String name) {
        return new Map<String, Object>{
            'elementName' => name,
            'type' => 'Knowledge',
            'typicalQuestion' => 'How do I return a product?',
            'description' => 'Full description',
            'summary' => 'Short summary',
            'sourceLocation' => 'p. 3'
        };
    }

    @IsTest
    static void getReturnsTheContextCatalogue() {
        System.runAs(KnowledgeImportTestUsers.admin()) {
            insert new Knowledge_Import_Context__c(Context_Type__c = 'Country', Name = 'France', Code__c = 'FR');
            RestContext.request = new RestRequest();
            RestContext.request.httpMethod = 'GET';
            RestContext.response = new RestResponse();
            KnowledgeImportRest.catalogue();
            Assert.areEqual(200, RestContext.response.statusCode);
            List<Object> types = (List<Object>) ((Map<String, Object>) JSON.deserializeUntyped(RestContext.response.responseBody.toString())).get('contexts');
            Assert.areEqual(5, types.size());
            Assert.areEqual(1, ((List<Object>) ((Map<String, Object>) types[0]).get('values')).size());
        }
    }

    @IsTest
    static void savesImportAndItems() {
        Map<String, Object> out;
        User admin = KnowledgeImportTestUsers.admin();
        System.runAs(admin) {
            Test.startTest();
            Map<String, Object> untyped = item('Exchanges');
            untyped.remove('type');
            out = call(new Map<String, Object>{
                'fileName' => 'guide.pdf',
                'items' => new List<Object>{ item('Returns policy'), untyped }
            });
            Test.stopTest();
        }
        Assert.areEqual(201, out.get('status'), String.valueOf(out));
        Knowledge_Import__c imp;
        // Read as the admin: the deploying user may not have the permission set yet.
        System.runAs(admin) {
            imp = [
                SELECT File_Name__c, Import_Date__c, Item_Count__c,
                    (SELECT Element_Name__c, Status__c, Typical_Question__c, Summary__c, Description__c, Source_Location__c FROM Items__r ORDER BY Name)
                FROM Knowledge_Import__c WHERE Id = :(Id) out.get('importId')
            ];
        }
        Assert.areEqual('guide.pdf', imp.File_Name__c);
        Assert.isNotNull(imp.Import_Date__c);
        Assert.areEqual(2, imp.Item_Count__c, 'an item without a type is a Knowledge element');
        Assert.areEqual('p. 3', imp.Items__r[0].Source_Location__c);
        Assert.areEqual('New', imp.Items__r[0].Status__c);
        Assert.areEqual('How do I return a product?', imp.Items__r[0].Typical_Question__c);
        Assert.areEqual('Short summary', imp.Items__r[0].Summary__c);
        Assert.areEqual('Full description', imp.Items__r[1].Description__c);
        Assert.areEqual(2, ((List<Object>) out.get('itemIds')).size());
    }

    @IsTest
    static void otherTypesAreRefused() {
        Map<String, Object> out;
        System.runAs(KnowledgeImportTestUsers.admin()) {
            Map<String, Object> scenario = item('Angry return');
            scenario.put('type', 'Scenario');
            out = call(new Map<String, Object>{ 'fileName' => 'guide.pdf', 'items' => new List<Object>{ item('Ok'), scenario } });
        }
        Assert.areEqual(400, out.get('status'));
        Assert.isTrue(String.valueOf(out.get('error')).contains('Item 2'), String.valueOf(out));
        Assert.isTrue(String.valueOf(out.get('error')).contains('only Knowledge'), String.valueOf(out));
        Assert.areEqual(0, [SELECT COUNT() FROM Knowledge_Import__c], 'a refused import saves nothing');
        Assert.isTrue(KnowledgeImportRest.isKnowledge(' knowledge '));
        Assert.isTrue(KnowledgeImportRest.isKnowledge(null));
    }

    @IsTest
    static void itemsGetTheirContexts() {
        System.runAs(KnowledgeImportTestUsers.admin()) {
            insert new List<Knowledge_Import_Context__c>{
                new Knowledge_Import_Context__c(Context_Type__c = 'Country', Name = 'France', Code__c = 'FR', Sort_Order__c = 1),
                new Knowledge_Import_Context__c(Context_Type__c = 'Country', Name = 'United Kingdom', Code__c = 'UK', Sort_Order__c = 2),
                new Knowledge_Import_Context__c(Context_Type__c = 'Channel', Name = 'Online', Code__c = 'ONLINE')
            };
            Map<String, Object> k = item('Returns');
            k.put('customerFacing', true);
            k.put('comment', 'The table and the slides disagree on the label.');
            k.put('contexts', new Map<String, Object>{ 'Country' => new List<Object>{ 'UK', 'FR' }, 'Channel' => new List<Object>{ 'ONLINE' } });
            Map<String, Object> out = call(new Map<String, Object>{ 'fileName' => 'guide.pdf', 'items' => new List<Object>{ k } });
            Assert.areEqual(201, out.get('status'), String.valueOf(out));
            Knowledge_Import_Item__c row = [SELECT Context_1__c, Context_2__c, Customer_Facing__c, Comment__c, Quality_Flag__c FROM Knowledge_Import_Item__c];
            Assert.isTrue(row.Customer_Facing__c);
            Assert.areEqual('The table and the slides disagree on the label.', row.Comment__c);
            Assert.isTrue(String.isBlank(row.Quality_Flag__c), 'no flag without a quality issue');
            Assert.areEqual('FR;UK', row.Context_1__c);
            Assert.areEqual('ONLINE', row.Context_2__c);
            Assert.isTrue(KnowledgeImportRest.isTrue('TRUE'));
            Assert.isFalse(KnowledgeImportRest.isTrue('no'));

            k.put('contexts', new Map<String, Object>{ 'Country' => new List<Object>{ 'XX' } });
            out = call(new Map<String, Object>{ 'fileName' => 'guide2.pdf', 'items' => new List<Object>{ k } });
            Assert.areEqual(400, out.get('status'));
            Assert.isTrue(String.valueOf(out.get('error')).contains('Allowed: FR, UK'), String.valueOf(out));
            k.put('contexts', 'FR');
            Assert.areEqual(400, call(new Map<String, Object>{ 'fileName' => 'guide3.pdf', 'items' => new List<Object>{ k } }).get('status'));
            Assert.areEqual(1, [SELECT COUNT() FROM Knowledge_Import__c], 'a refused import saves nothing');
        }
    }

    @IsTest
    static void customerContentIsKeptApartFromTheInternalKnowledge() {
        System.runAs(KnowledgeImportTestUsers.admin()) {
            Map<String, Object> k = item('Returns');
            k.put('description', '<p>Internal: check the order in the back office, then send the label.</p>');
            k.put('customerContent', '<p>You can return your order within 30 days.</p>');
            Map<String, Object> internalOnly = item('Promo codes');
            Map<String, Object> out = call(new Map<String, Object>{ 'fileName' => 'guide.pdf', 'items' => new List<Object>{ k, internalOnly } });
            Assert.areEqual(201, out.get('status'), String.valueOf(out));
            Map<String, Knowledge_Import_Item__c> rows = new Map<String, Knowledge_Import_Item__c>();
            for (Knowledge_Import_Item__c r : [SELECT Element_Name__c, Description__c, Customer_Facing_Content__c, Customer_Facing__c FROM Knowledge_Import_Item__c]) {
                rows.put(r.Element_Name__c, r);
            }
            Assert.isTrue(rows.get('Returns').Description__c.contains('back office'), 'the internal knowledge stays in Description');
            Assert.isTrue(rows.get('Returns').Customer_Facing_Content__c.contains('30 days'), 'the customer version has its own field');
            Assert.isTrue(rows.get('Returns').Customer_Facing__c, 'customer content makes the element customer facing');
            Assert.isNull(rows.get('Promo codes').Customer_Facing_Content__c);
            Assert.isFalse(rows.get('Promo codes').Customer_Facing__c, 'internal knowledge only');
        }
    }

    @IsTest
    static void qualityCheckIsSavedOnTheImportAndItems() {
        System.runAs(KnowledgeImportTestUsers.admin()) {
            Map<String, Object> k = item('Returns');
            k.put('quality', new Map<String, Object>{ 'verdict' => 'minor issues', 'completeness' => 4, 'accuracy' => '5', 'notes' => '<p><strong>Missing details</strong></p><ul><li>Misses the UK window.</li></ul>', 'headline' => '1 missing detail' });
            Map<String, Object> out = call(new Map<String, Object>{
                'fileName' => 'guide.pdf',
                'quality' => new Map<String, Object>{ 'status' => 'Warnings', 'review' => '<p><strong>2 pages</strong> not referenced</p>', 'pageCount' => 12 },
                'items' => new List<Object>{ k }
            });
            Assert.areEqual(201, out.get('status'), String.valueOf(out));
            Knowledge_Import__c imp = [
                SELECT Quality_Status__c, Quality_Review__c, Page_Count__c,
                    (SELECT Quality_Verdict__c, Completeness_Score__c, Accuracy_Score__c, Quality_Notes__c FROM Items__r)
                FROM Knowledge_Import__c
            ];
            Assert.areEqual('Warnings', imp.Quality_Status__c);
            Assert.areEqual(12, imp.Page_Count__c);
            Assert.isTrue(imp.Quality_Review__c.contains('not referenced'));
            Assert.areEqual('Minor issues', imp.Items__r[0].Quality_Verdict__c);
            Assert.areEqual(4, imp.Items__r[0].Completeness_Score__c);
            Assert.areEqual(5, imp.Items__r[0].Accuracy_Score__c);
            Assert.isTrue(imp.Items__r[0].Quality_Notes__c.contains('Misses the UK window.'), 'the findings are in Quality Notes');
            Knowledge_Import_Item__c flagged = [SELECT Comment__c, Quality_Flag__c FROM Knowledge_Import_Item__c WHERE Knowledge_Import__c = :imp.Id];
            Assert.areEqual('Quality check (Minor issues): 1 missing detail. See Quality Notes.', flagged.Comment__c, 'a one-line alert, not a copy of the notes');
            Assert.isTrue(flagged.Quality_Flag__c.contains('flag_red'), flagged.Quality_Flag__c);

            k.put('quality', new Map<String, Object>{ 'verdict' => 'Great' });
            Assert.areEqual(400, call(new Map<String, Object>{ 'fileName' => 'b.pdf', 'items' => new List<Object>{ k } }).get('status'));
            k.put('quality', new Map<String, Object>{ 'accuracy' => 7 });
            Assert.areEqual(400, call(new Map<String, Object>{ 'fileName' => 'c.pdf', 'items' => new List<Object>{ k } }).get('status'));
            k.remove('quality');
            Assert.areEqual(400, call(new Map<String, Object>{ 'fileName' => 'd.pdf', 'quality' => new Map<String, Object>{ 'status' => 'OK' }, 'items' => new List<Object>{ k } }).get('status'));
            Assert.areEqual(400, call(new Map<String, Object>{ 'fileName' => 'e.pdf', 'quality' => new Map<String, Object>{ 'pageCount' => 'many' }, 'items' => new List<Object>{ k } }).get('status'));
            Assert.areEqual(400, call(new Map<String, Object>{ 'fileName' => 'f.pdf', 'quality' => 'good', 'items' => new List<Object>{ k } }).get('status'));
            Assert.areEqual(1, [SELECT COUNT() FROM Knowledge_Import__c], 'refused imports save nothing');
        }
    }

    @IsTest
    static void typicalQuestionsAreStoredOnePerLine() {
        System.runAs(KnowledgeImportTestUsers.admin()) {
            Map<String, Object> k = item('Returns');
            k.remove('typicalQuestion');
            k.put('typicalQuestions', new List<Object>{ ' How do I return it? ', 'Can I return  a gift?', 'how do i return it?', '' });
            Map<String, Object> out = call(new Map<String, Object>{ 'fileName' => 'q.pdf', 'items' => new List<Object>{ k } });
            Assert.areEqual(201, out.get('status'), String.valueOf(out));
            Assert.areEqual('How do I return it?\nCan I return a gift?',
                [SELECT Typical_Question__c FROM Knowledge_Import_Item__c WHERE Knowledge_Import__c = :(Id) out.get('importId')].Typical_Question__c,
                'trimmed, de-duplicated (case-insensitive), blanks dropped, one per line');
            List<Object> many = new List<Object>();
            for (Integer n = 1; n <= 11; n++) many.add('Question ' + n + '?');
            k.put('typicalQuestions', many);
            out = call(new Map<String, Object>{ 'fileName' => 'q2.pdf', 'items' => new List<Object>{ k } });
            Assert.areEqual(400, out.get('status'));
            Assert.isTrue(String.valueOf(out).contains('at most 10'), String.valueOf(out));
            k.put('typicalQuestions', 'not a list');
            Assert.areEqual(400, call(new Map<String, Object>{ 'fileName' => 'q3.pdf', 'items' => new List<Object>{ k } }).get('status'));
        }
    }

    @IsTest
    static void emptyItemsCreatesImportOnly() {
        Map<String, Object> out;
        System.runAs(KnowledgeImportTestUsers.admin()) {
            out = call(new Map<String, Object>{ 'fileName' => 'deck.pptx', 'items' => new List<Object>() });
        }
        Assert.areEqual(201, out.get('status'), String.valueOf(out));
        Assert.areEqual(1, [SELECT COUNT() FROM Knowledge_Import__c]);
        Assert.areEqual(0, [SELECT COUNT() FROM Knowledge_Import_Item__c]);
    }

    @IsTest
    static void badInputIsRejected() {
        System.runAs(KnowledgeImportTestUsers.admin()) {
            Assert.areEqual(400, call('not json').get('status'));
            Assert.areEqual(400, call(new Map<String, Object>{ 'items' => new List<Object>() }).get('status'));
            Assert.areEqual(400, call(new Map<String, Object>{ 'fileName' => 'a.pdf', 'items' => 'x' }).get('status'));
            Assert.areEqual(400, call(new Map<String, Object>{ 'fileName' => 'a.pdf', 'items' => new List<Object>{ item('') } }).get('status'));
            Assert.areEqual(400, call(new Map<String, Object>{ 'fileName' => 'a.pdf', 'items' => new List<Object>{ 'text' } }).get('status'));
        }
    }

    @IsTest
    static void nonAdminIsRejected() {
        Map<String, Object> out;
        System.runAs(KnowledgeImportTestUsers.standard()) {
            out = call(new Map<String, Object>{ 'fileName' => 'guide.pdf' });
            RestContext.response = new RestResponse();
            KnowledgeImportRest.catalogue();
            Assert.areEqual(403, RestContext.response.statusCode);
        }
        Assert.areEqual(403, out.get('status'));
    }
}
