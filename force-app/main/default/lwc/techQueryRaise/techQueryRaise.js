import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import saveComment from '@salesforce/apex/OpportunityCommentController.saveComment';

export default class OpportunityComment extends LightningElement {

    @api recordId;         // Gets the Opportunity Id from the page
    @track isModalOpen = false;
    @track commentText = '';

    // Open the modal
    openModal() {
        this.isModalOpen = true;
    }

    // Close the modal
    closeModal() {
        this.isModalOpen = false;
        this.commentText = '';
    }

    // Capture what user types
    handleCommentChange(event) {
        this.commentText = event.target.value;
    }

    // Save comment via Apex
    saveComment() {
        if (!this.commentText) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: 'Please enter a comment before saving.',
                    variant: 'error'
                })
            );
            return;
        }

        saveComment({ recordId: this.recordId, comment: this.commentText })
            .then(() => {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Success',
                        message: 'Comment saved successfully!',
                        variant: 'success'
                    })
                );
                this.closeModal();
            })
            .catch(error => {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Error',
                        message: error.body.message,
                        variant: 'error'
                    })
                );
            });
    }
}