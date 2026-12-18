import { LightningElement } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import getSetupApex from "@salesforce/apex/KnowledgeImportArticle.getSetup";
import saveSetupApex from "@salesforce/apex/KnowledgeImportArticle.saveSetup";
import { errorMessage, fill } from "c/kiUtils";
import LABELS from "./labels";

const L = LABELS;
const DEFAULT_ROWS = [
    { source: "Element_Name__c", target: "Title" },
    { source: "Summary__c", target: "Summary" }
];

/**
 * Knowledge Import Setup tab: which Knowledge Import Item field fills which field of the org's
 * Knowledge article when Create Draft Article runs, plus the record type and language of the
 * draft. Several rows may fill one article field (joined in row order). Saved as JSON on the
 * Knowledge_Import_Setup__mdt record (Metadata API deployment, applies a few seconds later).
 * Server: KnowledgeImportArticle.
 */
export default class KiArticleSetup extends LightningElement {
    L = L;
    loading = true;
    saving = false;
    error;
    data;
    recordType = "";
    language = "";
    rows = [];
    saved = "";
    seq = 0;

    connectedCallback() {
        this.load();
    }

    async load() {
        this.loading = true;
        this.error = undefined;
        try {
            this.data = await getSetupApex();
            const m = this.data.mapping || {};
            this.apply(m.recordType, m.language, m.fields);
            this.saved = this.snapshot;
        } catch (e) {
            this.error = errorMessage(e);
        } finally {
            this.loading = false;
        }
    }

    apply(recordType, language, fields) {
        this.recordType = recordType || "";
        this.language = language || "";
        this.rows = (fields || []).map((f) => ({ key: "r" + this.seq++, source: f.source || "", target: f.target || "" }));
    }

    get available() {
        return this.data && this.data.available;
    }
    get notAvailable() {
        return this.data && !this.data.available;
    }
    get usingDefault() {
        return this.data && !this.data.stored;
    }
    get introText() {
        return fill(L.intro, { object: this.data.objectLabel, api: this.data.objectApiName });
    }
    get targetHeader() {
        return fill(L.target, { object: this.data.objectLabel });
    }
    get recordTypeOptions() {
        return [{ label: L.defaultRecordType, value: "" }, ...(this.data.recordTypes || [])];
    }
    get languageOptions() {
        const def = (this.data.languages || []).find((o) => o.value === this.data.defaultLanguage);
        return [{ label: fill(L.defaultLanguage, { language: def ? def.label : this.data.defaultLanguage || "" }), value: "" }, ...(this.data.languages || [])];
    }
    get sourceOptions() {
        return this.data.sources || [];
    }
    get targetOptions() {
        return (this.data.targets || []).map((t) => ({ label: t.label + " (" + t.value + ")", value: t.value })).sort((a, b) => a.label.localeCompare(b.label));
    }
    get rowViews() {
        const targets = Object.fromEntries((this.data.targets || []).map((t) => [t.value, t]));
        return this.rows.map((r, index) => {
            const t = targets[r.target];
            return { ...r, index, typeText: t ? fill(t.rich ? L.richField : L.plainField, { length: t.length }) : "" };
        });
    }
    get snapshot() {
        return JSON.stringify({ recordType: this.recordType, language: this.language, fields: this.rows.map((r) => ({ source: r.source, target: r.target })) });
    }
    get saveDisabled() {
        return this.saving || this.snapshot === this.saved;
    }

    handleRecordType(event) {
        this.recordType = event.detail.value;
    }
    handleLanguage(event) {
        this.language = event.detail.value;
    }
    handleRow(event) {
        const i = Number(event.target.dataset.index);
        const field = event.target.dataset.field;
        this.rows = this.rows.map((r, k) => (k === i ? { ...r, [field]: event.detail.value } : r));
    }
    handleAdd() {
        this.rows = [...this.rows, { key: "r" + this.seq++, source: "", target: "" }];
    }
    handleRemove(event) {
        const i = Number(event.currentTarget.dataset.index);
        this.rows = this.rows.filter((r, k) => k !== i);
    }
    handleDefault() {
        this.apply("", "", DEFAULT_ROWS);
    }
    handleRevert() {
        const s = JSON.parse(this.saved);
        this.apply(s.recordType, s.language, s.fields);
    }

    async handleSave() {
        const incomplete = this.rows.some((r) => !r.source !== !r.target);
        if (incomplete) {
            this.dispatchEvent(new ShowToastEvent({ title: L.notSaved, message: L.incomplete, variant: "error" }));
            return;
        }
        this.saving = true;
        try {
            await saveSetupApex({ mappingJson: this.snapshot });
            this.saved = this.snapshot;
            this.data = { ...this.data, stored: true };
            this.dispatchEvent(new ShowToastEvent({ title: L.savedTitle, message: L.savedMsg, variant: "success" }));
        } catch (e) {
            this.dispatchEvent(new ShowToastEvent({ title: L.notSaved, message: errorMessage(e), variant: "error" }));
        } finally {
            this.saving = false;
        }
    }
}
