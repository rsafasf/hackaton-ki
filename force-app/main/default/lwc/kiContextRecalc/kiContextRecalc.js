import { LightningElement, api } from "lwc";
import { CloseActionScreenEvent } from "lightning/actions";
import { notifyRecordUpdateAvailable } from "lightning/uiRecordApi";
import startApex from "@salesforce/apex/KnowledgeImportContextRecalc.start";
import recalcItemApex from "@salesforce/apex/KnowledgeImportContextRecalc.recalcItem";
import { errorMessage, fill } from "c/kiUtils";
import LABELS from "./labels";

const L = LABELS;

/**
 * Recalculate Contexts (quick action of a Knowledge Import): tags each element again with the
 * current context values and their definitions, one call at a time, and shows what changed.
 * Stopping keeps the elements already done. Server: KnowledgeImportContextRecalc.
 */
export default class KiContextRecalc extends LightningElement {
    L = L;
    _recordId;
    loading = true;
    running = false;
    stopRequested = false;
    finished = false;
    error;
    types = [];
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
            this.types = res.types || [];
            this.items = res.items || [];
        } catch (e) {
            this.error = errorMessage(e);
        } finally {
            this.loading = false;
        }
    }

    get noValues() {
        return !this.loading && !this.error && this.types.length === 0;
    }
    get hasItems() {
        return this.items.length > 0 && this.types.length > 0;
    }
    get noItems() {
        return !this.loading && !this.error && this.types.length > 0 && this.items.length === 0;
    }
    get typesText() {
        return fill(L.types, { types: this.types.join(", ") });
    }
    get countText() {
        return fill(L.count, { count: this.items.length });
    }
    get canStart() {
        return !this.loading && !this.running && !this.finished && this.hasItems && !this.error;
    }
    get progress() {
        return this.items.length ? Math.round((this.current * 100) / this.items.length) : 0;
    }
    get progressText() {
        const item = this.items[Math.min(this.current, this.items.length - 1)];
        return fill(L.working, { n: Math.min(this.current + 1, this.items.length), total: this.items.length, name: item ? item.name : "" });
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
        let done = 0;
        let changed = 0;
        let failed = 0;
        for (this.current = 0; this.current < this.items.length; this.current++) {
            if (this.stopRequested) break;
            const item = this.items[this.current];
            try {
                // One call per element keeps each transaction within the limits.
                // eslint-disable-next-line no-await-in-loop
                const res = await recalcItemApex({ itemId: item.id });
                done++;
                if (res.changed) {
                    changed++;
                    touched.push({ recordId: item.id });
                    const lines = (res.changes || []).map((c, i) => ({ key: item.id + i, text: fill(L.change, c) }));
                    this.results = [...this.results, { key: item.id, name: item.name, label: L.changed, cls: "slds-badge slds-theme_warning", lines }];
                } else {
                    this.results = [...this.results, { key: item.id, name: item.name, label: L.unchanged, cls: "slds-badge", lines: [] }];
                }
            } catch (e) {
                failed++;
                this.results = [...this.results, { key: item.id, name: item.name, label: L.failed, cls: "slds-badge slds-badge_inverse", detail: errorMessage(e), lines: [] }];
            }
        }
        this.doneText = fill(this.stopRequested ? L.stopped : L.done, { done, changed, failed });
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
