import { LightningElement, api } from 'lwc';

/**
 * Multi-stage "Run All" pipeline stepper (#8).
 *
 * Run All silently chains four operations — select content → extract image/PDF descriptions →
 * optimize the article body → generate the summary — behind a single generic progress bar. This
 * component exposes that pipeline as a 4-node stepper plus a detail card so the user can see which
 * stage is live, what already finished, and how long the whole run has taken.
 *
 * Purely presentational: the parent (KI_Optimizer_SVCLWC) owns the callouts, polling
 * and stage transitions, and hands this component a fully-computed `stages` view model each time the
 * pipeline advances. The only state this component owns is a 1-second elapsed-time ticker derived
 * from `startTimestamp` — we show honest ELAPSED time, not an invented countdown, because there's no
 * historical timing data to compute a real ETA from.
 *
 * The visual language (node circles, connecting lines, detail card) mirrors mockups/enhancements.html
 * section 8, adapted to the shared SLDS-token palette used by kiProcessingProgress.
 */
export default class AikoRunAllStepper extends LightningElement {
    // [{ key, label, status }] — status is 'done' | 'active' | 'todo' | 'error' | 'skipped'.
    @api stages = [];
    // Detail-card headline for the live stage, e.g. "Optimizing article body…".
    @api activeTitle = '';
    // Muted sub-line summarizing pipeline progress, e.g. "✓ Extracted 8 images, 2 PDFs · summary queued".
    @api activeDetail = '';
    // 'running' | 'success' | 'error' — drives the detail-card bar (animated vs solid) and its color.
    @api pipelineState = 'running';
    // Epoch ms when Run All started. The elapsed clock ticks from here while running, then freezes.
    @api startTimestamp;

    // Live elapsed milliseconds, refreshed by a 1s ticker so the label advances smoothly between the
    // parent's 10–15s polls (which would otherwise make elapsed jump in coarse steps).
    _elapsedMs = 0;
    _ticker = null;

    connectedCallback() {
        this.syncElapsed();
        this.startTicker();
    }

    disconnectedCallback() {
        this.stopTicker();
    }

    // Re-evaluate the ticker whenever the parent flips pipelineState to a terminal value: freeze the
    // clock on success/error, resume it if we somehow return to running.
    renderedCallback() {
        if (this.isRunning && !this._ticker) {
            this.startTicker();
        } else if (!this.isRunning && this._ticker) {
            this.stopTicker();
            this.syncElapsed(); // capture the final elapsed value once
        }
    }

    startTicker() {
        if (this._ticker || !this.isRunning) {
            return;
        }
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        this._ticker = setInterval(() => this.syncElapsed(), 1000);
    }

    stopTicker() {
        if (this._ticker) {
            clearInterval(this._ticker);
            this._ticker = null;
        }
    }

    syncElapsed() {
        if (!this.startTimestamp) {
            this._elapsedMs = 0;
            return;
        }
        this._elapsedMs = Math.max(0, Date.now() - this.startTimestamp);
    }

    get isRunning() {
        return this.pipelineState === 'running';
    }

    get isError() {
        return this.pipelineState === 'error';
    }

    // --- Stepper node view model ---------------------------------------------

    /**
     * Map each stage to its render shape: the icon glyph, the CSS classes for the node and its
     * trailing connector line, and assistive text. The connector line after a node is "filled" once
     * that node is done (or skipped) — a skipped stage still lets the line read as traversed.
     */
    get displayStages() {
        const stages = this.stages || [];
        const lastIndex = stages.length - 1;
        return stages.map((stage, index) => {
            const status = stage.status || 'todo';
            const traversed = status === 'done' || status === 'skipped';
            return {
                key: stage.key || `stage-${index}`,
                label: stage.label || '',
                nodeClass: this.nodeClass(status),
                iconClass: this.iconClass(status),
                glyph: this.nodeGlyph(status, index),
                isLast: index === lastIndex,
                lineClass: traversed ? 'aiko-step-line aiko-step-line_done' : 'aiko-step-line',
                assistiveStatus: this.assistiveStatus(status)
            };
        });
    }

    get hasStages() {
        return (this.stages || []).length > 0;
    }

    nodeClass(status) {
        switch (status) {
            case 'done':
                return 'aiko-step aiko-step_done';
            case 'active':
                return 'aiko-step aiko-step_active';
            case 'error':
                return 'aiko-step aiko-step_error';
            case 'skipped':
                return 'aiko-step aiko-step_skipped';
            default:
                return 'aiko-step aiko-step_todo';
        }
    }

    iconClass(status) {
        switch (status) {
            case 'done':
                return 'aiko-step-ic aiko-step-ic_done';
            case 'active':
                return 'aiko-step-ic aiko-step-ic_active';
            case 'error':
                return 'aiko-step-ic aiko-step-ic_error';
            case 'skipped':
                return 'aiko-step-ic aiko-step-ic_skipped';
            default:
                return 'aiko-step-ic aiko-step-ic_todo';
        }
    }

    // Done → ✓, error → ✕, skipped → – (dash), otherwise the 1-based step number.
    nodeGlyph(status, index) {
        switch (status) {
            case 'done':
                return '✓';
            case 'error':
                return '✕';
            case 'skipped':
                return '–';
            default:
                return String(index + 1);
        }
    }

    assistiveStatus(status) {
        switch (status) {
            case 'done':
                return 'completed';
            case 'active':
                return 'in progress';
            case 'error':
                return 'failed';
            case 'skipped':
                return 'skipped';
            default:
                return 'not started';
        }
    }

    // --- Detail card ---------------------------------------------------------

    // Show the detail card whenever there's a headline to show (running or terminal summary).
    get showDetail() {
        return !!this.activeTitle || !!this.activeDetail;
    }

    // Bar fill class: animated indeterminate stripe while running, solid state color when terminal.
    get barFillClass() {
        if (this.isRunning) {
            return 'aiko-bar-fill aiko-bar-fill_indeterminate';
        }
        if (this.isError) {
            return 'aiko-bar-fill aiko-bar-fill_error';
        }
        return 'aiko-bar-fill aiko-bar-fill_success';
    }

    get elapsedLabel() {
        return `${this.formatElapsed(this._elapsedMs)} elapsed`;
    }

    // "0s" / "45s" / "1m 05s" / "12m 03s" — seconds zero-padded once minutes appear.
    formatElapsed(ms) {
        const totalSeconds = Math.floor((ms || 0) / 1000);
        const minutes = Math.floor(totalSeconds / 60);
        const seconds = totalSeconds % 60;
        if (minutes === 0) {
            return `${seconds}s`;
        }
        return `${minutes}m ${String(seconds).padStart(2, '0')}s`;
    }
}
