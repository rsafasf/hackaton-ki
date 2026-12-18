import { LightningElement, api, track } from 'lwc';

export default class AikoContentSelectionInline extends LightningElement {
    @api images = [];
    @api pdfs = [];
    @api showImages = false;
    @api showPdfs = false;
    @api isVisible = false; // Controls inline visibility

    @track selectedImageIds = new Set();
    @track selectedPdfIds = new Set();
    @track selectedType = 'IMAGE'; // 'IMAGE' or 'PDF'
    @track filterText = '';

    _initialized = false;

    // Performance optimization: image cache
    imageCache = new Map();
    
    connectedCallback() {
        // Don't initialize here - wait for data from parent
        console.log('AikoContentSelectionInline connected');
        this.setupLazyLoading();
    }

    disconnectedCallback() {
        // Clean up intersection observer
        if (this.intersectionObserver) {
            this.intersectionObserver.disconnect();
        }
        // Clean up
        this._initialized = false;
    }

    setupLazyLoading() {
        // Set up Intersection Observer for lazy loading
        if ('IntersectionObserver' in window) {
            this.intersectionObserver = new IntersectionObserver(
                (entries) => {
                    entries.forEach((entry) => {
                        if (entry.isIntersecting) {
                            const img = entry.target;
                            const src = img.getAttribute('data-src');
                            if (src) {
                                this.loadImage(img, src);
                                this.intersectionObserver.unobserve(img);
                            }
                        }
                    });
                },
                {
                    rootMargin: '50px',
                    threshold: 0.1
                }
            );
        }
    }

    renderedCallback() {
        // Initialize when component becomes visible and has data
        if (this.isVisible && !this._initialized && (this.images.length > 0 || this.pdfs.length > 0)) {
            console.log('AikoContentSelectionInline initializing with data:', {
                imagesCount: this.images.length,
                pdfsCount: this.pdfs.length,
                showImages: this.showImages,
                showPdfs: this.showPdfs
            });
            this.initializeComponent();
        }

        // Set up lazy loading for newly rendered images
        this.setupImageLazyLoading();
        
        // Update tristate checkbox state
        this.updateSelectAllCheckboxState();
    }
    
    // Update the tristate checkbox indeterminate state
    updateSelectAllCheckboxState() {
        const checkbox = this.template.querySelector('input[name="selectAll"]');
        if (checkbox) {
            checkbox.indeterminate = this.selectAllIndeterminate;
        }
    }

    setupImageLazyLoading() {
        // Only set up if Intersection Observer is supported
        if (this.intersectionObserver && this.template) {
            const lazyImages = this.template.querySelectorAll('.lazy-image:not([src])');
            lazyImages.forEach(img => {
                this.intersectionObserver.observe(img);
            });
        }
    }


    initializeComponent() {
        if (this._initialized) return; // Prevent multiple initializations
        
        console.log('Initializing component with:', {
            images: this.images,
            pdfs: this.pdfs,
            showImages: this.showImages,
            showPdfs: this.showPdfs
        });
        
        // Initialize selection state - select all items by default (matching modal behavior)
        this.selectedImageIds = new Set((this.images || []).map(img => img.id));
        this.selectedPdfIds = new Set((this.pdfs || []).map(pdf => pdf.id));
        
        console.log('Selected IDs after init:', {
            selectedImageIds: Array.from(this.selectedImageIds),
            selectedPdfIds: Array.from(this.selectedPdfIds)
        });
        
        // Set selectedType based on what should be shown
        if (this.showImages && !this.showPdfs) {
            this.selectedType = 'IMAGE';
        } else if (this.showPdfs && !this.showImages) {
            this.selectedType = 'PDF';
        } else if (this.showImages && this.showPdfs) {
            this.selectedType = 'IMAGE'; // Default to images when both are shown
        }

        // Update the images/pdfs arrays with the selection state
        this.updateImageSelection();
        this.updatePdfSelection();

        this._initialized = true;
        console.log('Component initialization complete. SelectAllChecked should be:', this.selectAllChecked);
    }

    @api
    show() {
        this.isVisible = true;
    }

    @api
    hide() {
        this.isVisible = false;
        this._initialized = false; // Reset for next time
    }

    @api
    updateData(images, pdfs, showImages, showPdfs) {
        console.log('UpdateData called with:', { images, pdfs, showImages, showPdfs });
        
        this.images = images || [];
        this.pdfs = pdfs || [];
        this.showImages = showImages || false;
        this.showPdfs = showPdfs || false;
        
        // Reset initialization flag so component can re-initialize with new data
        this._initialized = false;
        
        // If component is visible, re-initialize immediately
        if (this.isVisible && (this.images.length > 0 || this.pdfs.length > 0)) {
            this.initializeComponent();
        }
    }


    handleSelectAllType(event) {
        const checked = event.target.checked;
        
        if (this.showImages && this.showPdfs) {
            // When both types are shown, toggle based on selectedType
            if (this.selectedType === 'IMAGE') {
                if (checked) {
                    this.selectedImageIds = new Set(this.images.map(img => img.id));
                } else {
                    this.selectedImageIds = new Set();
                }
                this.updateImageSelection();
            } else {
                if (checked) {
                    this.selectedPdfIds = new Set(this.pdfs.map(pdf => pdf.id));
                } else {
                    this.selectedPdfIds = new Set();
                }
                this.updatePdfSelection();
            }
        } else if (this.showImages) {
            // Only images are shown
            if (checked) {
                this.selectedImageIds = new Set(this.images.map(img => img.id));
            } else {
                this.selectedImageIds = new Set();
            }
            this.updateImageSelection();
        } else if (this.showPdfs) {
            // Only PDFs are shown
            if (checked) {
                this.selectedPdfIds = new Set(this.pdfs.map(pdf => pdf.id));
            } else {
                this.selectedPdfIds = new Set();
            }
            this.updatePdfSelection();
        }
    }

    handleImageSelect(event) {
        const id = event.target.dataset.id;
        if (event.target.checked) {
            this.selectedImageIds.add(id);
        } else {
            this.selectedImageIds.delete(id);
        }
        this.updateImageSelection();
    }

    handlePdfSelect(event) {
        const id = event.target.dataset.id;
        if (event.target.checked) {
            this.selectedPdfIds.add(id);
        } else {
            this.selectedPdfIds.delete(id);
        }
        this.updatePdfSelection();
    }

    updateImageSelection() {
        this.images = this.images.map(img => ({ ...img, selected: this.selectedImageIds.has(img.id) }));
    }

    updatePdfSelection() {
        this.pdfs = this.pdfs.map(pdf => ({ ...pdf, selected: this.selectedPdfIds.has(pdf.id) }));
    }

    get isConfirmDisabled() {
        return this.selectedImageIds.size === 0 && this.selectedPdfIds.size === 0;
    }

    get hasImages() {
        return this.images && this.images.length > 0;
    }

    get hasPdfs() {
        return this.pdfs && this.pdfs.length > 0;
    }

    handleCancel() {
        this.isVisible = false;
        this._initialized = false; // Reset for next time
        this.dispatchEvent(new CustomEvent('cancel'));
    }

    handleConfirm() {
        this.isVisible = false;
        this._initialized = false; // Reset for next time
        this.dispatchEvent(new CustomEvent('confirm', {
            detail: {
                selectedImageIds: Array.from(this.selectedImageIds),
                selectedPdfIds: Array.from(this.selectedPdfIds)
            }
        }));
    }

    handleTypeToggle(event) {
        event.preventDefault();
        const type = event.target.dataset.type;
        console.log('Toggle to type:', type);
        
        // Only allow toggling if both types are available (Run All scenario)
        if (type && type !== this.selectedType && this.showImages && this.showPdfs) {
            this.selectedType = type;
            console.log('Selected type updated to:', this.selectedType);
            
            // Update select all checkbox state for new type
            this.updateSelectAllCheckboxState();
        }
    }

    handleThumbnailClick(event) {
        event.stopPropagation();
        const url = event.target.dataset.url || event.currentTarget.dataset.url;
        if (url) {
            window.open(url, '_blank', 'noopener,noreferrer');
        }
    }

    truncatedName(name) {
        return name && name.length > 40 ? name.slice(0, 37) + '...' : name;
    }
    
    // Smart truncation with middle ellipsis for better readability
    smartTruncatedName(name) {
        if (!name || name.length <= 35) return name;
        
        // Find the last dot for file extension
        const lastDotIndex = name.lastIndexOf('.');
        if (lastDotIndex === -1 || lastDotIndex < 10) {
            // No extension or very short filename
            return name.slice(0, 15) + '…' + name.slice(-17);
        }
        
        const extension = name.slice(lastDotIndex);
        const baseName = name.slice(0, lastDotIndex);
        
        if (baseName.length <= 25) {
            return name; // Short enough, don't truncate
        }
        
        // Truncate the basename, keeping extension
        const availableLength = 32 - extension.length;
        const halfLength = Math.floor(availableLength / 2);
        return baseName.slice(0, halfLength) + '…' + baseName.slice(-halfLength) + extension;
    }

    formatFileSize(bytes) {
        if (!bytes || bytes === 0) return 'Unknown';
        const sizes = ['Bytes', 'KB', 'MB', 'GB'];
        const i = Math.floor(Math.log(bytes) / Math.log(1024));
        return Math.round(bytes / Math.pow(1024, i)) + ' ' + sizes[i];
    }

    formatDate(dateString) {
        if (!dateString) return 'Unknown';
        try {
            const date = new Date(dateString);
            return date.toLocaleDateString('en-US', { 
                month: 'short', 
                day: 'numeric', 
                year: 'numeric' 
            });
        } catch (e) {
            return 'Unknown';
        }
    }

    get truncatedImages() {
        return (this.images || []).map(img => ({
            ...img,
            truncatedName: this.truncatedName(img.name),
            smartTruncatedName: this.smartTruncatedName(img.name),
            size: this.formatFileSize(img.size),
            date: this.formatDate(img.date),
            typeBadge: 'IMG',
            checkboxId: `checkbox-img-${img.id}`,
            accessibleLabel: `Image: ${img.name}, ${this.formatFileSize(img.size)}, ${this.formatDate(img.date)}`,
            cardClass: this.selectedImageIds.has(img.id) ? 'aiko-card aiko-card--selected' : 'aiko-card',
            selected: this.selectedImageIds.has(img.id)
        }));
    }

    get truncatedPdfs() {
        return (this.pdfs || []).map(pdf => ({
            ...pdf,
            truncatedName: this.truncatedName(pdf.name),
            smartTruncatedName: this.smartTruncatedName(pdf.name),
            size: this.formatFileSize(pdf.size),
            date: this.formatDate(pdf.date),
            typeBadge: 'PDF',
            checkboxId: `checkbox-pdf-${pdf.id}`,
            accessibleLabel: `PDF: ${pdf.name}, ${this.formatFileSize(pdf.size)}, ${this.formatDate(pdf.date)}`,
            cardClass: this.selectedPdfIds.has(pdf.id) ? 'aiko-card aiko-card--selected' : 'aiko-card',
            selected: this.selectedPdfIds.has(pdf.id)
        }));
    }

    get allFiles() {
        const images = (this.truncatedImages || []).map(img => ({ ...img, isImage: true, isPdf: false, type: 'IMAGE' }));
        const pdfs = (this.truncatedPdfs || []).map(pdf => ({ ...pdf, isImage: false, isPdf: true, type: 'PDF' }));
        return [...images, ...pdfs];
    }

    get filteredFiles() {
        let files = this.allFiles;
        
        // Filter by what should be shown based on parent component flags
        if (this.showImages && this.showPdfs) {
            // Show both types, filter by selectedType
            files = files.filter(f => f.type === this.selectedType);
        } else if (this.showImages) {
            // Only show images
            files = files.filter(f => f.type === 'IMAGE');
        } else if (this.showPdfs) {
            // Only show PDFs
            files = files.filter(f => f.type === 'PDF');
        }
        
        // Apply text filter
        if (this.filterText && this.filterText.trim()) {
            const filter = this.filterText.trim().toLowerCase();
            files = files.filter(f => (f.name || '').toLowerCase().includes(filter));
        }

        // Add accessibility labels
        return files.map(file => ({
            ...file,
            checkboxLabel: `Select ${file.name || 'file'}`,
            thumbnailLabel: `View full image of ${file.name || 'image'}`,
            imageAlt: `Thumbnail of ${file.name || 'image'}`
        }));
    }

    get selectAllChecked() {
        let checked = false;
        
        if (this.showImages && this.showPdfs) {
            // When both types are shown, check based on selectedType
            if (this.selectedType === 'IMAGE') {
                checked = this.selectedImageIds.size === this.images.length && this.images.length > 0;
            } else {
                checked = this.selectedPdfIds.size === this.pdfs.length && this.pdfs.length > 0;
            }
        } else if (this.showImages) {
            // Only images are shown - should be checked by default if images exist
            checked = this.selectedImageIds.size === this.images.length && this.images.length > 0;
        } else if (this.showPdfs) {
            // Only PDFs are shown - should be checked by default if PDFs exist  
            checked = this.selectedPdfIds.size === this.pdfs.length && this.pdfs.length > 0;
        }
        
        console.log('selectAllChecked computed:', {
            checked,
            showImages: this.showImages,
            showPdfs: this.showPdfs,
            selectedType: this.selectedType,
            selectedImageIds: this.selectedImageIds.size,
            selectedPdfIds: this.selectedPdfIds.size,
            imagesLength: this.images.length,
            pdfsLength: this.pdfs.length
        });
        
        return checked;
    }
    
    // Tristate Select All - indeterminate when partially selected
    get selectAllIndeterminate() {
        if (this.showImages && this.showPdfs) {
            // When both types are shown, check based on selectedType
            if (this.selectedType === 'IMAGE') {
                const hasSelected = this.selectedImageIds.size > 0;
                const allSelected = this.selectedImageIds.size === this.images.length;
                return hasSelected && !allSelected && this.images.length > 0;
            } else {
                const hasSelected = this.selectedPdfIds.size > 0;
                const allSelected = this.selectedPdfIds.size === this.pdfs.length;
                return hasSelected && !allSelected && this.pdfs.length > 0;
            }
        } else if (this.showImages) {
            // Only images are shown
            const hasSelected = this.selectedImageIds.size > 0;
            const allSelected = this.selectedImageIds.size === this.images.length;
            return hasSelected && !allSelected && this.images.length > 0;
        } else if (this.showPdfs) {
            // Only PDFs are shown
            const hasSelected = this.selectedPdfIds.size > 0;
            const allSelected = this.selectedPdfIds.size === this.pdfs.length;
            return hasSelected && !allSelected && this.pdfs.length > 0;
        }
        
        return false;
    }

    handleCardSelect(event) {
        event.stopPropagation();
        const id = event.target.dataset.id;
        const type = event.target.dataset.type;
        if (type === 'PDF') {
            this.handlePdfSelect(event);
        } else {
            this.handleImageSelect(event);
        }
    }

    handleFilterInput(event) {
        this.filterText = event.target.value;
    }

    handleCardClick(event) {
        event.preventDefault();
        event.stopPropagation();
        
        // First try to get file ID from the checkbox container (most direct)
        let fileId = event.currentTarget.dataset.fileId;
        
        // If not found, try to get it from the card element
        if (!fileId) {
            const card = event.currentTarget.closest('.aiko-card');
            if (card) {
                // Try to find the checkbox container inside the card
                const checkboxContainer = card.querySelector('[data-file-id]');
                if (checkboxContainer) {
                    fileId = checkboxContainer.dataset.fileId;
                }
                
                // Fallback: try to extract from the card's key attribute
                if (!fileId && card.getAttribute('key')) {
                    fileId = card.getAttribute('key');
                }
            }
        }
        
        if (!fileId) {
            console.error('Could not determine file ID for card click', event.currentTarget);
            return;
        }
        
        // Determine if it's an image or PDF based on current view
        let isImage = true;
        if (this.showImages && this.showPdfs) {
            // Both types shown, use selectedType
            isImage = this.selectedType === 'IMAGE';
        } else if (this.showPdfs && !this.showImages) {
            // Only PDFs shown
            isImage = false;
        }
        // If only images shown, isImage remains true (default)
        
        console.log('Card/checkbox clicked:', { 
            fileId, 
            isImage, 
            selectedType: this.selectedType,
            showImages: this.showImages,
            showPdfs: this.showPdfs 
        });
        
        // Toggle selection
        if (isImage) {
            if (this.selectedImageIds.has(fileId)) {
                this.selectedImageIds.delete(fileId);
                console.log('✅ Deselected image:', fileId);
            } else {
                this.selectedImageIds.add(fileId);
                console.log('✅ Selected image:', fileId);
            }
            this.updateImageSelection();
        } else {
            if (this.selectedPdfIds.has(fileId)) {
                this.selectedPdfIds.delete(fileId);
                console.log('✅ Deselected PDF:', fileId);
            } else {
                this.selectedPdfIds.add(fileId);
                console.log('✅ Selected PDF:', fileId);
            }
            this.updatePdfSelection();
        }
    }

    get shouldShowToggleButtons() {
        // Always show toggle area to display counts consistently
        // Whether it's individual actions or "Run All"
        return this.showImages || this.showPdfs;
    }

    get shouldShowImageToggle() {
        return this.showImages;
    }

    get shouldShowPdfToggle() {
        return this.showPdfs;
    }

    get selectAllLabel() {
        // Use showImages and showPdfs to determine what is currently being displayed
        // rather than what content is available
        if (this.showImages && this.showPdfs) {
            // Both types being shown (like "Run All") - use selected type
            return `Select All ${this.selectedType === 'IMAGE' ? 'Images' : 'PDFs'}`;
        } else if (this.showImages) {
            // Only images being shown
            return 'Select All Images';
        } else if (this.showPdfs) {
            // Only PDFs being shown
            return 'Select All PDFs';
        }
        return 'Select All';
    }

    get filteredFilesCount() {
        return this.filteredFiles.length;
    }

    get hasFilteredFiles() {
        return this.filteredFiles.length > 0;
    }

    get shouldShowComponent() {
        // Only show component if parent wants it visible AND there are actual files to extract
        // If no images AND no PDFs exist, don't show the selection interface at all
        // The parent component will handle showing the banner message instead
        const hasAnyActualContent = this.hasImages || this.hasPdfs;
        return this.isVisible && hasAnyActualContent;
    }
    
    // Selection Summary functionality
    get hasSelectedFiles() {
        return this.selectedImageIds.size > 0 || this.selectedPdfIds.size > 0;
    }
    
    get selectionSummaryText() {
        const totalSelected = this.selectedImageIds.size + this.selectedPdfIds.size;
        if (totalSelected === 1) {
            return '1 selected';
        }
        return `${totalSelected} selected`;
    }
    
    get totalSelectedSize() {
        let totalBytes = 0;
        
        // Add selected images
        this.images.forEach(img => {
            if (this.selectedImageIds.has(img.id)) {
                totalBytes += (img.size || 0);
            }
        });
        
        // Add selected PDFs  
        this.pdfs.forEach(pdf => {
            if (this.selectedPdfIds.has(pdf.id)) {
                totalBytes += (pdf.size || 0);
            }
        });
        
        return 'Total ' + this.formatFileSize(totalBytes);
    }

    get imageToggleClass() {
        const hasImages = this.images.length > 0;
        let classes = this.selectedType === 'IMAGE' ? 'aiko-toggle-btn active' : 'aiko-toggle-btn';
        if (!hasImages) {
            classes += ' empty-content';
        }
        // For single-type scenarios, make the non-relevant type non-interactive
        if (!this.showImages || (this.showImages && !this.showPdfs)) {
            classes += ' single-type';
        }
        return classes;
    }

    get pdfToggleClass() {
        const hasPdfs = this.pdfs.length > 0;
        let classes = this.selectedType === 'PDF' ? 'aiko-toggle-btn active' : 'aiko-toggle-btn';
        if (!hasPdfs) {
            classes += ' empty-content';
        }
        // For single-type scenarios, make the non-relevant type non-interactive
        if (!this.showPdfs || (this.showPdfs && !this.showImages)) {
            classes += ' single-type';
        }
        return classes;
    }

    get imageToggleLabel() {
        const count = this.images.length || 0;
        return `Images (${count})`;
    }

    get pdfToggleLabel() {
        const count = this.pdfs.length || 0;
        return `PDFs (${count})`;
    }

    get titleText() {
        // If both types are being shown (like "Run All"), show generic title
        if (this.showImages && this.showPdfs) {
            return 'Select Content to Extract';
        }
        
        // Otherwise, show specific title based on available content
        const hasImages = this.images.length > 0;
        const hasPdfs = this.pdfs.length > 0;
        
        if (this.showImages && hasImages) {
            return 'Select Images to Extract';
        } else if (this.showPdfs && hasPdfs) {
            return 'Select PDFs to Extract';
        } else {
            return 'Select Content to Extract';
        }
    }

    // Performance optimization methods
    loadImage(img, src) {
        // Check cache first
        if (this.imageCache.has(src)) {
            const cachedData = this.imageCache.get(src);
            if (cachedData.loaded) {
                img.src = src;
                img.classList.add('loaded');
                return;
            }
        }

        // Show loading state
        const container = img.closest('.lazy-image-container');
        if (container) {
            container.classList.add('loading');
        }

        // Load image
        const tempImg = new Image();
        tempImg.onload = () => {
            img.src = src;
            img.classList.add('loaded');
            container?.classList.remove('loading');
            container?.classList.add('loaded');
            
            // Cache the successful load
            this.imageCache.set(src, { loaded: true, error: false });
        };
        
        tempImg.onerror = () => {
            container?.classList.remove('loading');
            container?.classList.add('error');
            
            // Cache the error
            this.imageCache.set(src, { loaded: false, error: true });
        };
        
        tempImg.src = src;
    }

    handleImageLoad(event) {
        const img = event.target;
        const container = img.closest('.lazy-image-container');
        if (container) {
            container.classList.add('loaded');
            container.classList.remove('loading');
        }
    }

    handleImageError(event) {
        const img = event.target;
        const container = img.closest('.lazy-image-container');
        if (container) {
            container.classList.add('error');
            container.classList.remove('loading');
        }
    }

    // Enhanced empty state methods
    get emptyStateMessage() {
        if (this.filterText && this.filterText.length > 0) {
            return `No files match your search for "${this.filterText}". Try adjusting your search terms.`;
        }
        
        const hasImages = this.images.length > 0;
        const hasPdfs = this.pdfs.length > 0;
        
        if (this.showImages && this.showPdfs) {
            // "Run All" scenario
            if (!hasImages && !hasPdfs) {
                return 'This article doesn\'t contain any images or PDF attachments to extract from.';
            } else if (this.selectedType === 'IMAGE' && !hasImages) {
                return `No images available in this article. ${hasPdfs ? 'Switch to PDFs to see available content.' : 'This article only contains other types of content.'}`;
            } else if (this.selectedType === 'PDF' && !hasPdfs) {
                return `No PDFs available in this article. ${hasImages ? 'Switch to Images to see available content.' : 'This article only contains other types of content.'}`;
            }
        } else if (this.showImages && !hasImages) {
            return 'This article doesn\'t contain any images to extract from.';
        } else if (this.showPdfs && !hasPdfs) {
            return 'This article doesn\'t contain any PDF attachments to extract from.';
        }
        
        return 'No files are currently available for selection.';
    }

    get showClearFiltersAction() {
        return this.filterText && this.filterText.length > 0;
    }

    handleClearFilters() {
        this.filterText = '';
        const filterInput = this.template.querySelector('.aiko-filter-input');
        if (filterInput) {
            filterInput.value = '';
        }
    }

    // Handle checkbox selection changes
    handleCheckboxChange(event) {
        event.preventDefault();
        event.stopPropagation();

        const fileId = event.target.dataset.fileId || event.target.value;
        const isChecked = event.target.checked;

        console.log('Checkbox changed:', fileId, isChecked);

        // Find if this is an image or PDF
        const isImage = this.images.some(img => img.id === fileId);
        
        if (isImage) {
            if (isChecked) {
                this.selectedImageIds.add(fileId);
            } else {
                this.selectedImageIds.delete(fileId);
            }
            this.selectedImageIds = new Set(this.selectedImageIds); // Trigger reactivity
        } else {
            if (isChecked) {
                this.selectedPdfIds.add(fileId);
            } else {
                this.selectedPdfIds.delete(fileId);
            }
            this.selectedPdfIds = new Set(this.selectedPdfIds); // Trigger reactivity
        }

        console.log('Updated selections - Images:', this.selectedImageIds.size, 'PDFs:', this.selectedPdfIds.size);
    }
}
