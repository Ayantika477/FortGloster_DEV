import { LightningElement, api } from 'lwc';
import processCheckout from '@salesforce/apex/VisitCheckOutService.processCheckout';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import { RefreshEvent } from 'lightning/refresh';

export default class VisitCheckOut extends LightningElement {

    @api recordId;

    @api async invoke() {
        await this.handleCheckout();
    }

    getCurrentLocation() {
        return new Promise((resolve, reject) => {
            navigator.geolocation.getCurrentPosition(
                position => resolve({
                    latitude: position.coords.latitude,
                    longitude: position.coords.longitude
                }),
                error => reject(error.message),
                { enableHighAccuracy: true }
            );
        });
    }

    async handleCheckout() {

        try {

            const location = await this.getCurrentLocation();

            const result = await processCheckout({
                visitId: this.recordId,
                latitude: location.latitude,
                longitude: location.longitude
            });

            if (result === 'NO_CHECKIN') {
                this.showToast(
                    'Error',
                    'Cannot Check Out before Check In.',
                    'error'
                );
            } else {
                this.showToast(
                    'Success',
                    'Checked Out Successfully',
                    'success'
                );
            }

            //  Refresh record page automatically
            this.dispatchEvent(new RefreshEvent());
            this.dispatchEvent(new CloseActionScreenEvent());

        } catch (error) {
            this.showToast(
                'Error',
                error.body?.message || error,
                'error'
            );
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({ title, message, variant })
        );
    }
}