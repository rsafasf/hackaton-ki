import { LightningElement, api } from "lwc";
import { CloseActionScreenEvent } from "lightning/actions";
import { notifyRecordUpdateAvailable } from "lightning/uiRecordApi";
import startApex from "@salesforce/apex/KnowledgeImportCheck.start";
import checkItemApex from "@salesforce/apex/KnowledgeImportCheck.checkItem";
import finishApex from "@salesforce/apex/KnowledgeImportCheck.finish";
import { errorMessage, fill } from "c/kiUtils";
import LABELS from "./labels";

const L = LABELS;
const VERDICT = {
    duplicate: { label: L.verdictDuplicate, cls: "slds-badge slds-theme_warning" },
    missing: { label: L.verdictMissing, cls: "slds-badge slds-theme_error" },
    new: { label: L.verdictNew, cls: "slds-badge slds-theme_success" }
};

/**
 * Check for Existing Knowledge Articles (quick action of a Knowledge Import): lists the Knowledge
 * elements to check, then checks them one call at a time (each call searches the articles and
 * runs one comparison prompt), shows each verdict, and writes the summary section of the
 * Quality Review. Stopping keeps the elements already checked. Server: KnowledgeImportCheck.
 */
export default class KiKnowledgeCheck extends LightningElement {
    L = L;
    _recordId;
    loading = true;
    running = false;
    stopRequested = false;
    finished = false;
    error;
    objectLabel;
    items = [];
    results = [];
    current = 0;
    doneText;

    // A quick action sets recordId after connectedCallback: load when it arrives.
    @api
    get recordId() {
        return this._recordId;
    }
    set recordId(value) {
        const changed = value && value !== this._recordId;
        this._recordId = value;
        if (changed) this.load();
    }

    async load() {
        this.loading = true;
        this.error = undefined;
        try {
            const res = await startApex({ importId: this._recordId });
            this.objectLabel = res.objectLabel;
            this.items = res.items || [];
        } catch (e) {
            this.error = errorMessage(e);
        } finally {
            this.loading = false;
        }
    }

    get intro() {
        return fill(L.intro, { object: this.objectLabel || "Knowledge" });
    }
    get countText() {
        return fill(L.count, { count: this.items.length });
    }
    get hasItems() {
        return this.items.length > 0;
    }
    get canStart() {
        return !this.loading && !this.running && !this.finished && this.hasItems && !this.error;
    }
    get noItems() {
        return !this.loading && !this.error && !this.hasItems;
    }
    get progress() {
        return this.items.length ? Math.round((this.current * 100) / this.items.length) : 0;
    }
    get progressText() {
        const item = this.items[Math.min(this.current, this.items.length - 1)];
        return fill(L.checking, { n: Math.min(this.current + 1, this.items.length), total: this.items.length, name: item ? item.name : "" });
    }
    get showResults() {
        return this.results.length > 0;
    }
    get closeLabel() {
        return this.finished ? L.close : L.cancel;
    }

    async handleStart() {
        this.running = true;
        this.stopRequested = false;
        this.error = undefined;
        this.results = [];
        const touched = [{ recordId: this._recordId }];
        for (this.current = 0; this.current < this.items.length; this.current++) {
            if (this.stopRequested) break;
            const item = this.items[this.current];
            try {
                // One call per element keeps each transaction within the limits.
                // eslint-disable-next-line no-await-in-loop
                const res = await checkItemApex({ itemId: item.id });
                const v = VERDICT[res.verdict] || VERDICT.new;
                this.results = [...this.results, { key: item.id, name: item.name, label: v.label, cls: v.cls, articles: (res.articles || []).map((a, i) => ({ key: item.id + i, ...a })) }];
                touched.push({ recordId: item.id });
            } catch (e) {
                this.results = [...this.results, { key: item.id, name: item.name, label: L.failed, cls: "slds-badge slds-badge_inverse", detail: errorMessage(e), articles: [] }];
            }
        }
        try {
            const counts = await finishApex({ importId: this._recordId });
            this.doneText = fill(this.stopRequested ? L.stopped : L.done, counts);
        } catch (e) {
            this.error = errorMessage(e);
        }
        notifyRecordUpdateAvailable(touched);
        this.running = false;
        this.finished = true;
    }

    handleStop() {
        this.stopRequested = true;
    }

    handleClose() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }
}
