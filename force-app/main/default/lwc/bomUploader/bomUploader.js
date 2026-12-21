import { LightningElement, api } from 'lwc';
import updateLeadAndLinkFiles from '@salesforce/apex/BOMLeadConverter.updateLeadAndLinkFiles';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class BomUploader extends LightningElement {

    @api recordId;
    isLoading = false;

    handleUploadFinished(event) {

        

        const uploadedFiles = event.detail.files;

        if (!uploadedFiles || uploadedFiles.length === 0) {
            
            return;
        }

        

        // Extract document IDs
        const documentIds = uploadedFiles.map(file => {
          
            return file.documentId;
        });

        

        this.isLoading = true;

        updateLeadAndLinkFiles({
            leadId: this.recordId,
            documentIds: documentIds
        })
        .then(result => {
            

            this.isLoading = false;

            this.showToast('Success', 'Files uploaded and Lead updated', 'success');

            // Reload page
            window.location.reload();
        })
        .catch(error => {
            this.isLoading = false;
            let message = 'Unknown error';

            if (error.body) {
                if (Array.isArray(error.body)) {
                    message = error.body.map(e => e.message).join(', ');
                } else if (typeof error.body.message === 'string') {
                    message = error.body.message;
                }
            } else if (error.message) {
                message = error.message;
            }

          

            this.showToast('Error', message, 'error');
        });
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: title,
                message: message,
                variant: variant
            })
        );
    }
}