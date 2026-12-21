import { LightningElement, track, wire, api } from 'lwc';
import { getObjectInfo, getPicklistValuesByRecordType } from 'lightning/uiObjectInfoApi';
import PRODUCT_OBJECT from '@salesforce/schema/Product2';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import saveOpportunityProducts from '@salesforce/apex/ProductConfigControllerMTO.saveOpportunityProducts';
import deleteFiles from '@salesforce/apex/ProductConfigControllerMTO.deleteFiles';
import updateFileVisibility from '@salesforce/apex/ProductConfigControllerMTO.updateFileVisibility';
import createMTOUploadSession from '@salesforce/apex/ProductConfigControllerMTO.createMTOUploadSession';
import deleteMTOUploadedFile from '@salesforce/apex/ProductConfigControllerMTO.deleteMTOUploadedFile';
import cancelMTOUploadSession from '@salesforce/apex/ProductConfigControllerMTO.cancelMTOUploadSession';
import markMTOUploadSaved from '@salesforce/apex/ProductConfigControllerMTO.markMTOUploadSaved';


export default class ProductConfiguratorMTO extends LightningElement {

    // ── Public API ──────────────────────────────────────────────────────────
    @api oppName;
    @api oppId;

    // ── Tracked State ───────────────────────────────────────────────────────
    @track previewDescription = '';
    @track products = [];
    @track picklistData = {};

    // ── CHANGED: Two separate file buckets ─────────────────────────────────
    // Section 1 → 'Description & Weight'  (Costing Team / internal users only)
    // Section 2 → 'TDS & Others'          (All users on the Opportunity)
    @track uploadedFilesSection1 = [];
    @track uploadedFilesSection2 = [];

    @track isSaving = false;
    @track showFileError = false;
    @track mtoUploadSessionId;
    sessionCreationStarted = false;


    productCount = 0;
    recordTypeId;

    // ── Wire: Object Info ───────────────────────────────────────────────────
    @wire(getObjectInfo, { objectApiName: PRODUCT_OBJECT })
    objectInfo({ data, error }) {
        if (data) {
            this.recordTypeId = data.defaultRecordTypeId;
        } else if (error) {
            console.error('objectInfo error:', error);
        }
    }

    // ── Wire: Picklist Values ───────────────────────────────────────────────
    @wire(getPicklistValuesByRecordType, {
        objectApiName: PRODUCT_OBJECT,
        recordTypeId: '$recordTypeId'
    })
    picklistValues({ data, error }) {
        if (data) {
            this.picklistData = data.picklistFieldValues;
        } else if (error) {
            console.error('picklistValues error:', error);
        }
    }

  renderedCallback() {

    if (
        this.sessionCreationStarted ||
        this.mtoUploadSessionId ||
        !this.oppId
    ) {
        return;
    }

    this.sessionCreationStarted = true;

    createMTOUploadSession({
        oppId: this.oppId
    })
    .then(result => {

        this.mtoUploadSessionId = result;

    })
    .catch(error => {

        console.error(error);

        this.sessionCreationStarted = false;
    });
}



    // ── File Handling ───────────────────────────────────────────────────────

    // CHANGED: Section 1 handler — Description & Weight (Costing Team only)
    handleUploadSection1(event) {

        const files = event.detail.files.map(f => ({
            name: f.name,
            documentId: f.documentId,
            ext: f.name.split('.').pop().toUpperCase(),
            sizeLabel: 'Uploaded'
        }));

        this.uploadedFilesSection1 = [
            ...this.uploadedFilesSection1,
            ...files
        ];
    }


    // CHANGED: Section 2 handler — TDS & Others (All Users)

    handleUploadSection2(event) {
        const files = event.detail.files.map(f => ({
            name: f.name,
            documentId: f.documentId,
            ext: f.name.split('.').pop().toUpperCase(),
            sizeLabel: 'Uploaded'
        }));

        this.uploadedFilesSection2 = [
            ...this.uploadedFilesSection2,
            ...files
        ];

        const docIds = files.map(f => f.documentId);


        updateFileVisibility({
            docIds,
            visibility: 'SECTION2',
            oppId: this.oppId
        });

    }

    //if user clicks cross button after file uploads without save , then all uploaded files will deleted 
    disconnectedCallback() {

        if (
            this.mtoUploadSessionId &&
            !this.isSaved
        ) {
            cancelMTOUploadSession({
                uploadSessionId:
                    this.mtoUploadSessionId
            });
        }

        const allDocIds = [
            ...(this.uploadedFilesSection2 || [])
                .map(f => f.documentId)
        ];

        if (!allDocIds.length) return;

        deleteFiles({ docIds: allDocIds });
    }


    // CHANGED: Two remove handlers, one per section

    handleRemoveFileSection1(event) {

        const index =
            parseInt(event.target.dataset.index, 10);

        const file =
            this.uploadedFilesSection1[index];

        if (!file) return;

        deleteMTOUploadedFile({

            contentDocumentId: file.documentId,
            uploadSessionId: this.mtoUploadSessionId
        })
            .then(() => {

                this.uploadedFilesSection1.splice(index, 1);

                this.uploadedFilesSection1 =
                    [...this.uploadedFilesSection1];

                if (
                    this.uploadedFilesSection1.length === 0
                ) {
                    this.mtoUploadSessionId = null;
                }
            })
            .catch(err => {

                console.error(err);

                this.showToast(
                    'Error',
                    'Failed to delete file',
                    'error'
                );
            });
    }



    handleRemoveFileSection2(event) {
        const index = parseInt(event.target.dataset.index, 10);
        const file = this.uploadedFilesSection2[index];

        if (!file) return;

        deleteFiles({ docIds: [file.documentId] })
            .then(() => {
                this.uploadedFilesSection2.splice(index, 1); //
                this.uploadedFilesSection2 = [...this.uploadedFilesSection2];
            })
            .catch(err => {
                console.error('Delete failed', err);
                this.showToast('Error', 'Failed to delete file', 'error');
            });
    }




    // ── Description ─────────────────────────────────────────────────────────

    handleDescriptionChange(event) {
        this.previewDescription = event.target.value;
    }

    // ── Add Product ─────────────────────────────────────────────────────────

    handleAddProduct() {
        const desc = this.previewDescription ? this.previewDescription.trim() : '';

        if (!desc) {
            this.showToast('Error', 'Please enter a product description before adding.', 'error');
            return;
        }

        this.productCount++;

        const newProduct = { id: this.productCount, description: desc, rows: [] };
        this.addRow(newProduct);
        this.products = [...this.products, newProduct];
        this.previewDescription = '';
    }

    addRow(product) {
        const rowCount = product.rows.length + 1;
        product.rows.push({
            key: product.id + '.' + rowCount,
            srNo: product.id + '.' + ('0' + rowCount).slice(-2),
            numberOfCore: '',
            sizeOfConductor: ''
        });
    }

    // ── Add Row ─────────────────────────────────────────────────────────────

    handleAddRow(event) {
        const productId = event.target.dataset.id;
        const product = this.products.find(p => p.id == productId);
        const lastRow = product.rows[product.rows.length - 1];
        const hasError = !lastRow.numberOfCore || !lastRow.sizeOfConductor;

        this.template.querySelectorAll('lightning-combobox').forEach(el => {
            const field = el.dataset.field;
            const pid = el.dataset.productid;
            const idx = el.dataset.index;
            if (pid == productId && idx == product.rows.length - 1) {
                const isEmpty = (field === 'numberOfCore' || field === 'sizeOfConductor') && !el.value;
                el.setCustomValidity(isEmpty ? 'Required' : '');
                el.reportValidity();
            }
        });

        if (hasError) {
            this.showToast('Validation', 'Please fill Core and Conductor before adding a new row.', 'warning');
            return;
        }

        this.addRow(product);
        this.products = JSON.parse(JSON.stringify(this.products));
    }

    // ── Input Change ─────────────────────────────────────────────────────────

    handleInputChange(event) {
        const field = event.target.dataset.field;
        const index = event.target.dataset.index;
        const productId = event.target.dataset.productid;

        event.target.setCustomValidity('');
        event.target.reportValidity();

        const product = this.products.find(p => p.id == productId);
        product.rows[index][field] = event.target.value;
        this.products = [...this.products];
    }

    // ── Delete Row ───────────────────────────────────────────────────────────

    handleDeleteRow(event) {
        const index = parseInt(event.target.dataset.index, 10);
        const productId = event.target.dataset.productid;
        const product = this.products.find(p => p.id == productId);

        product.rows.splice(index, 1);

        if (product.rows.length === 0) {
            this.products = this.products.filter(p => p.id != productId);
        } else {
            this.products = [...this.products];
        }
    }

    // ── Save ─────────────────────────────────────────────────────────────────

    handleSave() {

        // CHANGED: 1. Validate — at least one file across either section
        const totalFileCount = this.uploadedFilesSection1.length + this.uploadedFilesSection2.length;
        if (totalFileCount === 0) {
            this.showFileError = true;
            this.showToast('Error', 'Please attach at least one file before saving.', 'error');
            return;
        }

        // 2. Validate: product rows (unchanged)
        let payload = [];
        let hasError = false;

        this.products.forEach(p => {
            p.rows.forEach(r => {
                if (!r.numberOfCore || !r.sizeOfConductor) hasError = true;
                payload.push({
                    description: p.description,
                    core: r.numberOfCore || '',
                    conductor: r.sizeOfConductor || ''
                });
            });
        });

        this.template.querySelectorAll('lightning-combobox').forEach(cb => {
            const field = cb.dataset.field;
            if ((field === 'numberOfCore' || field === 'sizeOfConductor') && !cb.value) {
                cb.setCustomValidity('Required');
            } else {
                cb.setCustomValidity('');
            }
            cb.reportValidity();
        });

        if (hasError) {
            this.showToast('Validation Error', 'Please fill all Core and Conductor fields.', 'error');
            return;
        }

        if (payload.length === 0) {
            this.showToast('Error', 'No product rows to save.', 'error');
            return;
        }


        this.isSaving = true;

        saveOpportunityProducts({
            oppId: this.oppId,
            dataList: JSON.stringify(payload)
        })
            .then(async () => {

                if (this.mtoUploadSessionId) {

                    await markMTOUploadSaved({
                        uploadSessionId:
                            this.mtoUploadSessionId
                    });
                }

                this.isSaved = true;
                this.showToast('Success', 'Products saved successfully!', 'success');


                setTimeout(() => {
                    window.location.reload();
                }, 1200);


                this.products = [];
                this.productCount = 0;
                this.uploadedFilesSection1 = [];
                this.uploadedFilesSection2 = [];
                this.showFileError = false;
            })
            .catch(error => {
                console.error('Save error:', error);
                const msg = error?.body?.message || 'Something went wrong.';
                this.showToast('Error', msg, 'error');
            })
            .finally(() => {
                this.isSaving = false;
            });
    }

    // ── Getters ──────────────────────────────────────────────────────────────

    get isTableEmpty() {
        return !this.products || this.products.length === 0;
    }

    // CHANGED: per-section presence flags (replaces single hasFiles)
    get hasFilesSection1() {
        return this.uploadedFilesSection1 && this.uploadedFilesSection1.length > 0;
    }

    get hasFilesSection2() {
        return this.uploadedFilesSection2 && this.uploadedFilesSection2.length > 0;
    }

    get oppNameFind() {
        return 'Opportunity – ' + (this.oppName || '');
    }

    get totalRowCount() {
        return this.products.reduce((sum, p) => sum + p.rows.length, 0);
    }

    get coreOptions() {
        return this.picklistData?.Number_of_Core__c?.values?.map(v => ({
            label: v.label,
            value: v.value
        })) || [];
    }

    get sizeOptions() {
        return this.picklistData?.Size_of_Conductor__c?.values?.map(v => ({
            label: v.label,
            value: v.value
        })) || [];
    }

    // ── Toast ────────────────────────────────────────────────────────────────

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}