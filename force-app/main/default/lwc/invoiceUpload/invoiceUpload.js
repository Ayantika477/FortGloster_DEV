// import { LightningElement, api, track } from 'lwc';
// import { CloseActionScreenEvent } from 'lightning/actions';
// import { ShowToastEvent } from 'lightning/platformShowToastEvent';

// export default class OpportunityFileUpload extends LightningElement {

//     @api recordId;  // Automatically gets Opportunity Id from the page
//     @track uploadedFiles = [];

//     // All accepted file formats
//     get acceptedFormats() {
//         return [
//             '.pdf', '.xls', '.xlsx',        // PDF & Excel
//             '.doc', '.docx',                 // Word
//             '.ppt', '.pptx',                 // PowerPoint
//             '.txt', '.csv',                  // Text & CSV
//             '.jpg', '.jpeg', '.png', '.gif', // Images
//             '.zip', '.rar',                  // Archives
//             '.mp4', '.mp3'                   // Media
//         ];
//     }

//     // Disable DONE button until at least one file is uploaded
//     get isDoneDisabled() {
//         return this.uploadedFiles.length === 0;
//     }

//     // Fires when upload is complete
//     handleUploadFinished(event) {
//         const files = event.detail.files;

//         files.forEach(file => {
//             this.uploadedFiles = [
//                 ...this.uploadedFiles,
//                 { documentId: file.documentId, name: file.name }
//             ];
//         });

//         this.dispatchEvent(
//             new ShowToastEvent({
//                 title: 'Upload Successful',
//                 message: `${files.length} file(s) uploaded to Related Files successfully!`,
//                 variant: 'success'
//             })
//         );
//     }

//     // Close the action screen on CANCEL
//     handleCancel() {
//         this.dispatchEvent(new CloseActionScreenEvent());
//     }

//     // Close the action screen on DONE
//     handleDone() {
//         this.dispatchEvent(
//             new ShowToastEvent({
//                 title: 'Done',
//                 message: 'All files are now available in Related Files!',
//                 variant: 'success'
//             })
//         );
//         this.dispatchEvent(new CloseActionScreenEvent());
//     }
// }

import { LightningElement, api, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { CloseActionScreenEvent } from 'lightning/actions';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import createInvoiceAndLinkFiles from '@salesforce/apex/OpportunityFileUploadController.createInvoiceAndLinkFiles';

export default class OpportunityFileUpload extends NavigationMixin(LightningElement) {
    @api recordId;
    @track uploadedFiles = [];
    @track isLoading = false;

    get acceptedFormats() {
        return [
            '.pdf', '.xls', '.xlsx',
            '.doc', '.docx',
            '.ppt', '.pptx',
            '.txt', '.csv',
            '.jpg', '.jpeg', '.png', '.gif',
            '.zip', '.rar',
            '.mp4', '.mp3'
        ];
    }

    get isDoneDisabled() {
        return this.uploadedFiles.length === 0 || this.isLoading;
    }

    handleUploadFinished(event) {
        const files = event.detail.files;
        files.forEach(file => {
            this.uploadedFiles = [
                ...this.uploadedFiles,
                { documentId: file.documentId, name: file.name }
            ];
        });

        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Files Ready',
                message: `${files.length} file(s) staged. Click SAVE to create the Invoice.`,
                variant: 'info'
            })
        );
    }

    handleCancel() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    async handleDone() {
        this.isLoading = true;

        try {
            const contentDocumentIds = this.uploadedFiles.map(f => f.documentId);

            const invoiceId = await createInvoiceAndLinkFiles({
                opportunityId: this.recordId,
                contentDocumentIds: contentDocumentIds
            });

            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Invoice Created',
                    message: `Invoice created and ${contentDocumentIds.length} file(s) linked successfully!`,
                    variant: 'success'
                })
            );

            // Navigate to the newly created Invoice record
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: invoiceId,
                    actionName: 'view'
                }
            });

            this.dispatchEvent(new CloseActionScreenEvent());

        } catch (error) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: error?.body?.message || 'Something went wrong.',
                    variant: 'error'
                })
            );
        } finally {
            this.isLoading = false;
        }
    }
}