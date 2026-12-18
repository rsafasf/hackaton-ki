import { LightningElement, api } from "lwc";
import { notifyRecordUpdateAvailable } from "lightning/uiRecordApi";
import getStateApex from "@salesforce/apex/KnowledgeImportContexts.getState";
import saveApex from "@salesforce/apex/KnowledgeImportContexts.save";
import { errorMessage } from "c/kiUtils";
import LABELS from "./labels";

const L = LABELS;

/**
 * Contexts of a Knowledge element (Knowledge Import Item record page): the countries, purchase
 * channels, customer segments, product categories and brands it applies to, chosen among the
 * active Knowledge Import Context values. Shown as one row per type (blank = all); edited with one
 * checkbox group per type. A Processed element is read-only. Server: KnowledgeImportContexts.
 */
export default class KiItemContexts extends LightningElement {
    @api recordId;
    L = L;
    state;
    loading = true;
    saving = false;
    editing = false;
    error;
    draft = {};

    connectedCallback() {
        this.load();
    }

    async load() {
        this.loading = true;
        this.error = undefined;
        try {
            this.state = await getStateApex({ itemId: this.recordId });
        } catch (e) {
            this.error = errorMessage(e);
        } finally {
            this.loading = false;
        }
    }

    /** The types that have at least one active value, with what is selected. */
    get rows() {
        if (!this.state) return [];
        const source = this.editing ? this.draft : this.state.selected;
        return this.state.types
            .filter((t) => t.values && t.values.length)
            .map((t) => {
                const chosen = source[t.type] || [];
                const byCode = new Map(t.values.map((v) => [v.code, v]));
                return {
                    key: t.type,
                    label: t.label,
                    definition: t.definition,
                    options: t.values.map((v) => ({ label: v.name + " (" + v.code + ")", value: v.code })),
                    value: chosen,
                    pills: chosen.map((c) => {
                        const v = byCode.get(c);
                        return { key: c, label: v ? v.name : c, title: v && v.definition ? v.definition : c };
                    }),
                    all: chosen.length === 0
                };
            });
    }

    get show() {
        return this.state && this.state.isKnowledge;
    }
    get noValues() {
        return this.state && this.rows.length === 0;
    }
    get canEdit() {
        return this.state && !this.state.readOnly && !this.editing && !this.noValues;
    }

    handleEdit() {
        this.draft = JSON.parse(JSON.stringify(this.state.selected));
        this.editing = true;
    }

    handleCancel() {
        this.editing = false;
        this.error = undefined;
    }

    handleChange(event) {
        this.draft = { ...this.draft, [event.target.dataset.type]: event.detail.value };
    }

    async handleSave() {
        this.saving = true;
        this.error = undefined;
        try {
            await saveApex({ itemId: this.recordId, codesJson: JSON.stringify(this.draft) });
            this.state = { ...this.state, selected: this.draft };
            this.editing = false;
            await notifyRecordUpdateAvailable([{ recordId: this.recordId }]);
        } catch (e) {
            this.error = errorMessage(e);
        } finally {
            this.saving = false;
        }
    }
}
