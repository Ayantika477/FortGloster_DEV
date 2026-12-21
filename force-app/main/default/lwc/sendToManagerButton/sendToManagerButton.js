import { LightningElement, wire } from 'lwc';
import sendToManager from '@salesforce/apex/SendToManagerService.sendToManager';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import { CurrentPageReference } from 'lightning/navigation';

export default class SendToManagerButton extends LightningElement {

    recordId;

    @wire(CurrentPageReference)
    getStateParameters(currentPageReference) {
        if (currentPageReference) {
            this.recordId = currentPageReference.state.recordId;
            console.log('RecordId:', this.recordId);

            if(this.recordId){
                this.process();
            }
        }
    }

    process(){

        sendToManager({ oppId: this.recordId })
        .then(() => {

            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Success',
                    message: 'Sent to Manager successfully',
                    variant: 'success'
                })
            );

            this.dispatchEvent(new CloseActionScreenEvent());

        })
        .catch(error => {

            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: error.body.message,
                    variant: 'error'
                })
            );

            this.dispatchEvent(new CloseActionScreenEvent());
        });
    }
}