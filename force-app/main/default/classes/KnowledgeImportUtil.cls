/**
 * Shared helpers of Knowledge Import: the admin check, user-facing errors, the prompt template
 * call, and the rich text conversions (HTML <-> plain text) used by prompts and article fields.
 */
public with sharing class KnowledgeImportUtil {
    public static final String ADMIN_PERMISSION = 'Knowledge_Import_Admin';
    public static final String ADMIN_ONLY = 'Only Knowledge Import Admins can do this (Knowledge Import Admin permission set).';

    public class PromptException extends Exception {}

    // ── access ──────────────────────────────────────────────────────────

    /** True for a Knowledge Import Admin (the Knowledge_Import_Admin custom permission). */
    public static Boolean isAdmin() {
        return FeatureManagement.checkPermission(ADMIN_PERMISSION);
    }

    /** Stops anyone but a Knowledge Import Admin. */
    public static void requireAdmin() {
        if (!isAdmin()) throw uiError(ADMIN_ONLY);
    }

    /** An error whose message the Lightning components show as is. */
    public static AuraHandledException uiError(String message) {
        AuraHandledException e = new AuraHandledException(message);
        e.setMessage(message);
        return e;
    }

    /** The same, with the message of an exception. */
    public static AuraHandledException uiError(Exception e) {
        return uiError(e.getMessage());
    }

    // ── prompt templates ────────────────────────────────────────────────

    /** Set by tests: what a prompt template returns (prompts cannot run in Apex tests). */
    @TestVisible
    static String testPromptResponse = '{}';

    /** Invokes a prompt template synchronously and returns its text. */
    public static String invokePrompt(String templateApiName, Map<String, Object> inputs) {
        if (Test.isRunningTest()) return testPromptResponse;
        Invocable.Action action = Invocable.Action.createCustomAction('generatePromptResponse', templateApiName);
        for (String key : inputs.keySet()) action.setInvocationParameter(key, inputValue(inputs.get(key)));
        List<Invocable.Action.Result> results = action.invoke();
        Invocable.Action.Result r = (results == null || results.isEmpty()) ? null : results[0];
        String error = (r == null || r.getErrors() == null || r.getErrors().isEmpty()) ? null : r.getErrors()[0].getMessage();
        return responseOf(templateApiName, r != null && r.isSuccess(), error, r == null ? null : r.getOutputParameters());
    }

    /** Prompt Engine rejects an empty input: an empty value is sent as "(none)". */
    @TestVisible
    static Object inputValue(Object value) {
        if (value == null || (value instanceof String && String.isBlank((String) value))) return '(none)';
        return value;
    }

    /** The prompt's text from the action result, or a PromptException naming the template. */
    @TestVisible
    static String responseOf(String templateApiName, Boolean success, String error, Map<String, Object> outputs) {
        if (success != true) throw new PromptException(templateApiName + ' failed: ' + (String.isBlank(error) ? 'unknown' : error));
        Object text = outputs == null ? null : outputs.get('promptResponse');
        return text == null ? null : String.valueOf(text);
    }

    // ── rich text ───────────────────────────────────────────────────────

    /**
     * Rich text as readable plain text for prompts and plain text fields: paragraphs and line breaks
     * kept, list items as "- " or "1. " lines, pictures as "[Image: alt]", tags removed, entities decoded.
     */
    public static String toText(String html) {
        if (String.isBlank(html)) return html;
        if (!isHtml(html)) return html.trim();
        String t = html.replaceAll('(?i)<img[^>]*?\\balt="([^"]*)"[^>]*>', '[Image: $1]').replaceAll('(?i)<br\\s*/?>', '\n').replaceAll('(?i)</p>|</div>|</h[1-6]>', '\n\n');
        // Numbered lists: each <ol> numbers its own items.
        Matcher ol = Pattern.compile('(?is)<ol[^>]*>(.*?)</ol>').matcher(t);
        String numbered = '';
        Integer last = 0;
        while (ol.find()) {
            numbered += t.substring(last, ol.start());
            Integer n = 0;
            for (String li : ol.group(1).split('(?i)<li[^>]*>')) {
                String item = li.replaceAll('(?i)</li>', '').trim();
                if (String.isNotBlank(item)) numbered += (++n) + '. ' + item + '\n';
            }
            numbered += '\n';
            last = ol.end();
        }
        t = numbered + t.substring(last);
        t = t.replaceAll('(?i)<li[^>]*>', '- ').replaceAll('(?i)</li>', '\n').replaceAll('(?i)</?(ul|ol)[^>]*>', '\n');
        t = t.replaceAll('<[^>]+>', '').unescapeHtml4().replace('\u00a0', ' ');
        return t.replaceAll('[ \\t]+\n', '\n').replaceAll('\n{3,}', '\n\n').trim();
    }

    /** True when the text holds HTML tags (rich text) rather than plain text. */
    public static Boolean isHtml(String s) {
        return s != null && Pattern.compile('(?i)<(p|br|ul|ol|li|strong|b|em|i|a|div|span|img)[\\s>/]').matcher(s).find();
    }

    /** Plain text with line breaks as HTML. */
    public static String toHtml(String text) {
        return text == null ? null : text.trim().escapeHtml4().replace('\r\n', '\n').replace('\n', '<br>');
    }
}
