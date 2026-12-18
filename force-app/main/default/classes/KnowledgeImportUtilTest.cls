@IsTest
private class KnowledgeImportUtilTest {
    @IsTest
    static void richTextBecomesReadableText() {
        String html = '<p><strong>Trigger</strong></p><p>A client asks to cancel &amp; refund.</p>'
            + '<ol><li>Check the status.</li><li>Ask ADV.<br>• if shipped</li></ol><ul><li>FR · 14 days</li></ul>';
        Assert.areEqual('Trigger\n\nA client asks to cancel & refund.\n\n1. Check the status.\n2. Ask ADV.\n• if shipped\n\n- FR · 14 days', KnowledgeImportUtil.toText(html));
        Assert.areEqual('plain\ntext', KnowledgeImportUtil.toText(' plain\ntext '));
        Assert.isNull(KnowledgeImportUtil.toText(null));
        Assert.isTrue(KnowledgeImportUtil.isHtml('<p>x</p>'));
        Assert.isFalse(KnowledgeImportUtil.isHtml('a < b'));
        Assert.areEqual('a &amp; b<br>c', KnowledgeImportUtil.toHtml(' a & b\nc '));
        Assert.isNull(KnowledgeImportUtil.toHtml(null));
    }

    @IsTest
    static void picturesBecomeTheirAltText() {
        String html = '<p>Open the order.</p><p><img src="https://x.file.force.com/servlet/rtaImage?eid=a&amp;refid=0EM" alt="Order screen: Status &amp; Refund buttons" width="600"></img></p>'
            + '<p><img src="/no-alt.png"></p>';
        Assert.areEqual('Open the order.\n\n[Image: Order screen: Status & Refund buttons]', KnowledgeImportUtil.toText(html));
        Assert.isTrue(KnowledgeImportUtil.isHtml('<img src="a.png" alt="x">'));
    }

    @IsTest
    static void promptHelpers() {
        Assert.areEqual('(none)', KnowledgeImportUtil.inputValue(null));
        Assert.areEqual('(none)', KnowledgeImportUtil.inputValue('  '));
        Assert.areEqual('7', KnowledgeImportUtil.inputValue('7'));
        Assert.areEqual('{"a":1}', KnowledgeImportUtil.responseOf('T', true, null, new Map<String, Object>{ 'promptResponse' => '{"a":1}' }));
        Assert.isNull(KnowledgeImportUtil.responseOf('T', true, null, null));
        try {
            KnowledgeImportUtil.responseOf('T', false, 'quota', null);
            Assert.fail('a failed prompt throws');
        } catch (KnowledgeImportUtil.PromptException e) {
            Assert.areEqual('T failed: quota', e.getMessage());
        }
        KnowledgeImportUtil.testPromptResponse = '{"ok":true}';
        Assert.areEqual('{"ok":true}', KnowledgeImportUtil.invokePrompt('T', new Map<String, Object>{ 'Input:X' => 'y' }));
    }

    @IsTest
    static void onlyAdminsPass() {
        System.runAs(KnowledgeImportTestUsers.admin()) {
            Assert.isTrue(KnowledgeImportUtil.isAdmin());
            KnowledgeImportUtil.requireAdmin();
        }
        System.runAs(KnowledgeImportTestUsers.standard()) {
            Assert.isFalse(KnowledgeImportUtil.isAdmin());
            try {
                KnowledgeImportUtil.requireAdmin();
                Assert.fail('non-admins are refused');
            } catch (AuraHandledException e) {
                Assert.areEqual(KnowledgeImportUtil.ADMIN_ONLY, e.getMessage());
            }
        }
        Assert.areEqual('boom', KnowledgeImportUtil.uiError(new KnowledgeImportUtil.PromptException('boom')).getMessage());
    }
}
