import { LightningElement, api } from 'lwc';

/**
 * Live per-item processing progress (#2) + extraction confidence (#5).
 *
 * Renders one row per image/PDF in a batch — a thumbnail chip + filename + size + a live status
 * pill (Queued / Processing / Done / Failed) — plus a confidence chip (#5). On terminal completion
 * it shows a summary ring (processed / total) and, when one or more items failed, a plain-language
 * failure card with a single "Retry failed" button that dispatches a `retry` event carrying ONLY the
 * failed ContentDocument IDs. Low-confidence Done items surface in a "needs review" queue.
 *
 * Purely presentational: the parent owns polling, state transitions and the retry callout. This
 * component derives all display data from the `items` payload built by
 * KI_Optimizer_SVC.checkJobStatus (backfilled by the parent's metadata cache so items
 * cleaned up before the first poll still carry a name + thumbnail).
 *
 * The visual language (thumb chips, tag pills, ring, failure card) mirrors mockups/enhancements.html
 * section 2, adapted to SLDS tokens.
 */
export default class AikoProcessingProgress extends LightningElement {
    // [{ contentDocId, name, type, size, thumbnailUrl, status, errorReason, confidence, isLowConfidence }]
    @api items = [];
    @api totalCount = 0;
    @api completedCount = 0;
    @api failedCount = 0;
    // 'processing' | 'partial-success' | 'success' | 'error'
    @api state = 'processing';

    // Confidence at or above this is "good"; below (and not null) is flagged for review. Mirrors the
    // Apex LOW_CONFIDENCE_THRESHOLD so client and server agree on what "needs review" means.
    LOW_CONFIDENCE_THRESHOLD = 0.7;

    // Ring colors (SLDS palette) — green when everything succeeded, amber when some items failed.
    RING_COLOR_OK = '#2e844a';
    RING_COLOR_WARN = '#fe9339';

    // --- Per-item view model -------------------------------------------------

    get displayItems() {
        return (this.items || []).map((item) => {
            const status = item.status || 'Queued';
            const name = item.name || '';
            // Infer image-ness from type OR the "Image_" title convention, so an item whose metadata
            // was cleaned up before the first poll still renders as an image (not a PDF placeholder).
            const isImage = item.type === 'IMAGE' || name.startsWith('Image_');
            const isDone = status === 'Done';
            const hasConfidence = item.confidence !== null && item.confidence !== undefined;
            return {
                ...item,
                key: item.contentDocId,
                displayName: this.smartTruncatedName(name) || (isImage ? 'Image' : 'Document'),
                fullName: name,
                subMeta: this.buildSubMeta(isImage, item.size),
                isImage,
                hasThumbnail: isImage && !!item.thumbnailUrl,
                // Full-bytes download URL derived from the rendition URL. Used as an onerror fallback:
                // renditions (THUMB720BY480) are generated asynchronously and often 404 in the seconds
                // right after upload, whereas the raw download is available immediately.
                thumbnailFallbackUrl: this.deriveDownloadUrl(item.thumbnailUrl),
                thumbClass: isImage ? 'aiko-thumb aiko-thumb_image' : 'aiko-thumb aiko-thumb_pdf',
                thumbIconName: isImage ? 'utility:image' : 'utility:pdf_ext',
                thumbAltText: isImage ? 'Image' : 'PDF',
                statusLabel: status,
                statusGlyph: this.statusGlyph(status),
                statusPillClass: this.statusPillClass(status),
                isProcessing: status === 'Processing',
                showConfidence: hasConfidence,
                // A finished item with no reported confidence gets an explicit "unverified" chip. Null
                // confidence isn't random: KI_ExtractionResult_SVC sets it when the model didn't return
                // the JSON contract and we fell back to its raw HTML — i.e. the extraction is
                // unverified, worth a glance, though not blocked. Never shown while still in flight (#5).
                showNotReported: isDone && !hasConfidence,
                confidenceLabel: this.confidenceLabel(item.confidence),
                confidenceBadgeClass: item.isLowConfidence
                    ? 'aiko-badge aiko-badge_confidence-low'
                    : 'aiko-badge aiko-badge_confidence',
                confidenceTitle: item.isLowConfidence
                    ? 'Low confidence — please review this extraction'
                    : 'Extraction confidence'
            };
        });
    }

    get hasItems() {
        return this.displayItems.length > 0;
    }

    get failedItems() {
        return this.displayItems.filter((i) => i.statusLabel === 'Failed');
    }

    get lowConfidenceItems() {
        return this.displayItems.filter((i) => i.isLowConfidence && i.statusLabel === 'Done');
    }

    // --- Terminal-state driven UI -------------------------------------------

    get isTerminal() {
        return this.state && this.state !== 'processing';
    }

    get hasFailures() {
        return (this.failedCount || 0) > 0;
    }

    // Only offer Retry once the whole batch is terminal — retrying while items are still in flight
    // would re-enqueue against a live coordinator set.
    get showRetry() {
        return this.isTerminal && this.hasFailures;
    }

    get hasLowConfidence() {
        return this.lowConfidenceItems.length > 0;
    }

    get lowConfidenceCount() {
        return this.lowConfidenceItems.length;
    }

    get needsReviewLabel() {
        return `Needs review (${this.lowConfidenceCount})`;
    }

    get retryButtonLabel() {
        return this.failedCount === 1 ? 'Retry failed item' : `Retry ${this.failedCount} failed items`;
    }

    get failureSummaryLabel() {
        return this.failedCount === 1
            ? '1 item failed to process'
            : `${this.failedCount} items failed to process`;
    }

    // --- Completion summary ring (terminal) ---------------------------------

    // Show the ring summary only once the batch is terminal (mirrors the mockup's "completed" panel).
    get showCompletionSummary() {
        return this.isTerminal && (this.totalCount || 0) > 0;
    }

    get ringPercent() {
        const total = this.totalCount || 0;
        if (total <= 0) {
            return 0;
        }
        return Math.round(((this.completedCount || 0) / total) * 100);
    }

    // CSS custom properties consumed by the conic-gradient ring in the stylesheet.
    get ringStyle() {
        const color = this.hasFailures ? this.RING_COLOR_WARN : this.RING_COLOR_OK;
        return `--aiko-ring-p:${this.ringPercent};--aiko-ring-c:${color}`;
    }

    get ringLabel() {
        return `${this.completedCount || 0}/${this.totalCount || 0}`;
    }

    get completionHeadline() {
        const done = this.completedCount || 0;
        const total = this.totalCount || 0;
        return `${done} of ${total} items processed`;
    }

    get completionSubtext() {
        if (this.hasFailures) {
            const n = this.failedCount || 0;
            return n === 1 ? '1 item failed' : `${n} items failed`;
        }
        return 'All items processed successfully';
    }

    // --- Events --------------------------------------------------------------

    handleRetry() {
        const failedContentDocIds = this.failedItems.map((i) => i.contentDocId);
        if (failedContentDocIds.length === 0) {
            return;
        }
        this.dispatchEvent(
            new CustomEvent('retry', {
                detail: { failedContentDocIds }
            })
        );
    }

    handleReviewItem(event) {
        const contentDocId = event.currentTarget.dataset.id;
        // The item name is the extraction container div id (Image_<kavId>_<refId>_<fieldId>), which
        // is exactly the id the sibling editor selects by — pass it so the editor can open this image.
        const divId = event.currentTarget.dataset.name;
        if (!contentDocId) {
            return;
        }
        this.dispatchEvent(
            new CustomEvent('reviewitem', {
                detail: { contentDocId, divId }
            })
        );
    }

    // Thumbnail load failed. First try the full-bytes download URL (renditions are generated
    // asynchronously and 404 in the seconds after upload; the raw download is available immediately).
    // Only if that also fails do we hide the img and let the placeholder icon show through, so a row
    // is never left with an empty box.
    handleThumbnailError(event) {
        const img = event.target;
        if (!img) {
            return;
        }
        const fallback = img.dataset.fallback;
        if (fallback && img.getAttribute('src') !== fallback) {
            img.setAttribute('src', fallback);
            return;
        }
        img.classList.add('aiko-thumb_broken');
    }

    // --- CSS / formatting helpers (mirrors kiContentSelection) --------

    statusPillClass(status) {
        switch (status) {
            case 'Done':
                return 'aiko-pill aiko-pill_ok';
            case 'Failed':
                return 'aiko-pill aiko-pill_err';
            case 'Processing':
                return 'aiko-pill aiko-pill_proc';
            default:
                return 'aiko-pill aiko-pill_queued';
        }
    }

    // Glyph shown inside the status pill (mirrors the mockup's ✓ / ⟳ / ✕). Queued has none.
    statusGlyph(status) {
        switch (status) {
            case 'Done':
                return '✓';
            case 'Failed':
                return '✕';
            case 'Processing':
                return '⟳';
            default:
                return '';
        }
    }

    confidenceLabel(confidence) {
        if (confidence === null || confidence === undefined) {
            return '';
        }
        return `${Math.round(confidence * 100)}% confidence`;
    }

    // Turn a rendition URL (…/renditionDownload?rendition=THUMB720BY480&versionId=<id>) into the
    // full-bytes download URL (…/download/<id>) used as the onerror fallback. Returns '' if the input
    // doesn't carry a versionId, so the caller simply skips the fallback.
    deriveDownloadUrl(renditionUrl) {
        if (!renditionUrl) {
            return '';
        }
        const match = /versionId=([^&]+)/.exec(renditionUrl);
        if (!match) {
            return '';
        }
        return `/sfc/servlet.shepherd/version/download/${match[1]}`;
    }

    buildSubMeta(isImage, size) {
        const parts = [isImage ? 'Image' : 'PDF'];
        const formattedSize = this.formatFileSize(size);
        if (formattedSize) {
            parts.push(formattedSize);
        }
        return parts.join(' · ');
    }

    smartTruncatedName(name) {
        if (!name || name.length <= 35) return name;

        const lastDotIndex = name.lastIndexOf('.');
        if (lastDotIndex === -1 || lastDotIndex < 10) {
            return name.slice(0, 15) + '…' + name.slice(-17);
        }

        const extension = name.slice(lastDotIndex);
        const baseName = name.slice(0, lastDotIndex);

        if (baseName.length <= 25) {
            return name;
        }

        const availableLength = 32 - extension.length;
        const halfLength = Math.floor(availableLength / 2);
        return baseName.slice(0, halfLength) + '…' + baseName.slice(-halfLength) + extension;
    }

    formatFileSize(bytes) {
        if (!bytes || bytes === 0) return '';
        const sizes = ['Bytes', 'KB', 'MB', 'GB'];
        const i = Math.floor(Math.log(bytes) / Math.log(1024));
        return Math.round(bytes / Math.pow(1024, i)) + ' ' + sizes[i];
    }
}
