import { LightningElement, api } from "lwc";
import { NavigationMixin } from "lightning/navigation";
import { CloseActionScreenEvent } from "lightning/actions";
import { notifyRecordUpdateAvailable } from "lightning/uiRecordApi";
import loadApex from "@salesforce/apex/KnowledgeImportArticle.load";
import createDraftApex from "@salesforce/apex/KnowledgeImportArticle.createDraft";
import { errorMessage, fill } from "c/kiUtils";
import LABELS from "./labels";

const L = LABELS;

/**
 * Create Draft Article quick action of a Knowledge Import Item: shows the article the mapping of
 * the Knowledge Import Setup tab will create (record type, language, fields), lets the title be
 * changed, then creates the draft and marks the element Processed. Server: KnowledgeImportArticle.
 */
export default class KiCreateArticle extends NavigationMixin(LightningElement) {
    L = L;
    _recordId;
    item;
    title = "";
    loading = true;
    busy = false;
    error;
    done;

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
            this.item = await loadApex({ itemId: this._recordId });
            this.title = (this.item.article && this.item.article.title) || this.item.name || "";
        } catch (e) {
            this.error = errorMessage(e);
        } finally {
            this.loading = false;
        }
    }

    get blocked() {
        return !this.done && this.item && this.item.blocked;
    }
    get showForm() {
        return !this.loading && !this.done && this.item && !this.item.blocked;
    }
    get article() {
        return (this.item && this.item.article) || {};
    }
    get articleError() {
        return this.article.error;
    }
    get articleHint() {
        return fill(L.articleHint, { object: this.article.objectLabel || "Knowledge" });
    }
    get articleRecordType() {
        return this.article.recordType || L.articleDefault;
    }
    get articleFields() {
        return (this.article.fields || []).filter((f) => f.target !== "Title");
    }
    get createDisabled() {
        return this.busy || !!this.articleError;
    }
    get doneText() {
        return fill(L.articleCreated, { name: this.done.recordName });
    }

    handleTitle(event) {
        this.title = event.detail.value;
    }

    handleCancel() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    handleOpen() {
        this[NavigationMixin.Navigate]({
            type: "standard__recordPage",
            attributes: { recordId: this.done.recordId, objectApiName: this.done.objectApiName, actionName: "view" }
        });
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    async handleCreate() {
        const input = this.template.querySelector("[data-required]");
        if (input && !input.reportValidity()) return;
        this.busy = true;
        this.error = undefined;
        try {
            this.done = await createDraftApex({ itemId: this._recordId, title: this.title });
            await notifyRecordUpdateAvailable([{ recordId: this._recordId }]);
        } catch (e) {
            this.error = errorMessage(e);
        } finally {
            this.busy = false;
        }
    }
}
