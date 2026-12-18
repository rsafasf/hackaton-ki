/**
 * Shared helpers of the Knowledge Import components.
 *
 * errorMessage: turns an Apex, wire or record error into the text shown to the user (record-save
 * errors carry their text in pageErrors / fieldErrors, wire errors come as a list). Technical
 * prefixes are removed and the common platform errors are said in plain words.
 * fill: a text with its {placeholders} replaced; unknown placeholders are kept.
 */

export const GENERIC_ERROR = "Something went wrong. Try again, or ask your administrator.";

const PLAIN = [
    [/INSUFFICIENT_ACCESS|insufficient access rights|INSUFFICIENT_PRIVILEGES/i, "You don't have access to do this. Ask your administrator."],
    [/ENTITY_IS_DELETED|entity is deleted/i, "This record was deleted."],
    [/UNABLE_TO_LOCK_ROW/i, "Someone else is updating this record. Try again in a moment."],
    [/Script-thrown exception/i, null],
    [/\b(429|rate limit)\b/i, "The AI service is busy. Try again in a minute."],
    [/\b(502|503|504)\b|PROVIDER_ERROR|timed out/i, "The AI service took too long to answer. Try again."]
];

function messagesOf(e) {
    if (!e) return [];
    if (typeof e === "string") return [e];
    if (Array.isArray(e)) return e.flatMap(messagesOf);
    const out = [];
    const body = e.body;
    if (Array.isArray(body)) out.push(...body.flatMap(messagesOf));
    else if (body) {
        if (body.message) out.push(body.message);
        (body.pageErrors || []).forEach((p) => p?.message && out.push(p.message));
        Object.values(body.fieldErrors || {}).forEach((list) => (list || []).forEach((f) => f?.message && out.push(f.message)));
        const output = body.output;
        if (output) {
            (output.errors || []).forEach((p) => p?.message && out.push(p.message));
            Object.values(output.fieldErrors || {}).forEach((list) => (list || []).forEach((f) => f?.message && out.push(f.message)));
        }
    }
    if (!out.length && e.detail && typeof e.detail === "object") out.push(...messagesOf(e.detail));
    if (!out.length && e.message) out.push(e.message);
    return out;
}

function plain(message) {
    for (const [pattern, text] of PLAIN) {
        if (pattern.test(message)) return text;
    }
    return String(message)
        .replace(/^(System\.)?[A-Za-z]+Exception:\s*/, "")
        .replace(/^[A-Z_]{6,}(, |: )/, "")
        .replace(/: \[[^\]]*\]$/, "")
        .trim();
}

/** The message to show for an error, else the fallback (a generic one by default). */
export function errorMessage(e, fallback = GENERIC_ERROR) {
    const texts = [...new Set(messagesOf(e).map(plain).filter((s) => s))];
    return texts.length ? texts.join(" ") : fallback || GENERIC_ERROR;
}

/** The text with its {placeholders} replaced; unknown placeholders are kept. */
export function fill(text, values) {
    return String(text ?? "").replace(/\{(\w+)\}/g, (m, k) => (values && values[k] != null ? String(values[k]) : m));
}
