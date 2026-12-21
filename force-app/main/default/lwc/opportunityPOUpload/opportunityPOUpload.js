import { LightningElement, api, track } from 'lwc';
import updateOpportunityAfterUpload from '@salesforce/apex/OpportunityPOUploadController.updateOpportunityAfterUpload';
import deleteUploadedFile from '@salesforce/apex/OpportunityPOUploadController.deleteUploadedFile';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';

export default class OpportunityPOUpload extends LightningElement {

 @api recordId;
  
    @track isLoading = false;
    //sessionCreationStarted = false;


    @track poFiles = [];
    @track gtpFiles = [];
    @track qapFiles = [];
    @track otherFiles = [];



    handlePOUpload(event) {

        const uploadedFiles = event.detail.files;

        uploadedFiles.forEach(file => {

            this.poFiles.push({
                name: file.name,
                documentId: file.documentId
            });

        });

        this.poFiles = [...this.poFiles];

        this.showToast(
            'Success',
            uploadedFiles.length + ' file(s) uploaded successfully',
            'success'
        );
    }

    handleGTPUpload(event) {

        const uploadedFiles = event.detail.files;

        uploadedFiles.forEach(file => {

            this.gtpFiles.push({
                name: file.name,
                documentId: file.documentId
            });

        });

        this.gtpFiles = [...this.gtpFiles];

        this.showToast(
            'Success',
            uploadedFiles.length + ' file(s) uploaded successfully',
            'success'
        );
    }

    handleOtherUpload(event) {

        const uploadedFiles = event.detail.files;

        uploadedFiles.forEach(file => {

            this.otherFiles.push({
                name: file.name,
                documentId: file.documentId
            });

        });

        this.otherFiles = [...this.otherFiles];

        this.showToast(
            'Success',
            uploadedFiles.length + ' file(s) uploaded successfully',
            'success'
        );
    }

    handleQAPUpload(event) {

        const uploadedFiles = event.detail.files;

        uploadedFiles.forEach(file => {

            this.qapFiles.push({
                name: file.name,
                documentId: file.documentId
            });

        });

        this.qapFiles = [...this.qapFiles];

        this.showToast(
            'Success',
            uploadedFiles.length + ' file(s) uploaded successfully',
            'success'
        );
    }

    async removeFile(event) {

        const documentId =
            event.currentTarget.dataset.id;

        try {

            await deleteUploadedFile({
                contentDocumentId: documentId
            });

            this.poFiles =
                this.poFiles.filter(
                    file => file.documentId !== documentId
                );

            this.gtpFiles =
                this.gtpFiles.filter(
                    file => file.documentId !== documentId
                );

            this.qapFiles =
                this.qapFiles.filter(
                    file => file.documentId !== documentId
                );

            this.otherFiles =
                this.otherFiles.filter(
                    file => file.documentId !== documentId
                );

           

            this.showToast(
                'Success',
                'File removed successfully',
                'success'
            );

        } catch (error) {

            this.showToast(
                'Error',
                error.body?.message ||
                'Failed to remove file',
                'error'
            );
        }
    }

    async handleSave() {

        try {

            const totalFiles =
                this.poFiles.length +
                this.gtpFiles.length +
                this.qapFiles.length +
                this.otherFiles.length;

            if (!totalFiles) {

                this.showToast(
                    'Error',
                    'Please upload at least one file',
                    'error'
                );

                return;
            }

          await updateOpportunityAfterUpload({
    opportunityId: this.recordId
});

            this.isSaved = true;

            this.showToast(
                'Success',
                'PO upload process completed',
                'success'
            );

            this.dispatchEvent(
                new CloseActionScreenEvent()
            );

            setTimeout(() => {
                window.location.reload();
            }, 1000);

        } catch (error) {

            this.showToast(
                'Error',
                error.body?.message ||
                'Save failed',
                'error'
            );
        }
    }

handleCancel() {

    this.dispatchEvent(
        new CloseActionScreenEvent()
    );
}

    showToast(title, message, variant) {

        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant
            })
        );
    }
}