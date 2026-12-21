import { LightningElement, api, track } from 'lwc';
import updateDocumentType from '@salesforce/apex/opportunityBoqTechDocumentController.updateDocumentType';
import { CloseActionScreenEvent } from 'lightning/actions';
import deleteFiles from '@salesforce/apex/opportunityBoqTechDocumentController.deleteFiles';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import updateOpportunityFlag from '@salesforce/apex/opportunityBoqTechDocumentController.updateOpportunityFlag';

export default class BoqDocumentUpload extends LightningElement {

     // ── Public API ──────────────────────────────────────────────────────────
    @api oppName;
    @api oppId;
    @api recordId;

    acceptedFormats = ['.pdf','.doc','.docx','.xlsx'];

    // ── CHANGED: Two separate file buckets ─────────────────────────────────
    // Section 1 → 'Description & Weight'  (Costing Team / internal users only)
    // Section 2 → 'TDS & Others'          (All users on the Opportunity)
    @track uploadedFilesSection1 = [];
    @track uploadedFilesSection2 = [];

    @track isSaving = false;
    @track showFileError = false;
    @track mtoUploadSessionId;
    sessionCreationStarted = false;

renderedCallback() {

    if (
        this.sessionCreationStarted ||
        this.mtoUploadSessionId ||
        !this.oppId
    ) {
        return;
    }

    this.sessionCreationStarted = true;

    console.log('oppId = ', this.oppId);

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
        files.forEach(file => {

        updateDocumentType({

        contentVersionId:file.contentVersionId,
        documentType:'BOQ'

        });

});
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

        files.forEach(file => {

         updateDocumentType({

        contentVersionId:file.contentVersionId,
        documentType:'Technical Specification'

    });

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
        parseInt(event.currentTarget.dataset.index,10);

    const file =
        this.uploadedFilesSection1[index];

    if(!file) return;

    deleteFiles({
        docIds:[file.documentId]
    })
    .then(() => {

        this.uploadedFilesSection1 =
            this.uploadedFilesSection1.filter(
                (_,i) => i !== index
            );

    })
    .catch(error => {

        console.error(error);

        this.showToast(
            'Error',
            'Unable to delete file',
            'error'
        );
    });
}


   handleRemoveFileSection2(event) {

    const index =
        parseInt(event.currentTarget.dataset.index,10);

    const file =
        this.uploadedFilesSection2[index];

    if(!file) return;

    deleteFiles({
        docIds:[file.documentId]
    })
    .then(() => {

        this.uploadedFilesSection2 =
            this.uploadedFilesSection2.filter(
                (_,i) => i !== index
            );

    });
}
     // CHANGED: per-section presence flags (replaces single hasFiles)
    get hasFilesSection1() {
        return this.uploadedFilesSection1 && this.uploadedFilesSection1.length > 0;
    }

    get hasFilesSection2() {
        return this.uploadedFilesSection2 && this.uploadedFilesSection2.length > 0;
    }

    

    handleBOQUpload(event) {

        const uploadedFiles = event.detail.files;

        this.updateType(
            uploadedFiles[0].contentVersionId,
            'BOQ'
        );
    }

    handleTechUpload(event) {

        const uploadedFiles = event.detail.files;

        this.updateType(
            uploadedFiles[0].contentVersionId,
            'Technical Specification'
        );
    }

    updateType(contentVersionId, type) {

        updateDocumentType({
            contentVersionId: contentVersionId,
            documentType: type
        });
    }
    handleSave() {

    const totalFileCount =
        this.uploadedFilesSection1.length +
        this.uploadedFilesSection2.length;

    if (totalFileCount === 0) {
        this.showFileError = true;
        return;
    }

    this.showFileError = false;

    console.log('oppId = ', this.oppId);
console.log('recordId = ', this.recordId);

        updateOpportunityFlag({
            oppId: this.recordId
        })
    .then(() => {

        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Success',
                message: 'Files uploaded successfully',
                variant: 'success'
            })
        );

        this.dispatchEvent(
            new CloseActionScreenEvent()
        );

         setTimeout(() => {
        window.location.reload();
    }, 1000);
    })
    
   

  .catch(error => {
    console.error(JSON.stringify(error));

    this.dispatchEvent(
        new ShowToastEvent({
            title: 'Error',
            message: error?.body?.message || 'Unknown error',
            variant: 'error'
        })
    );
});
}
}