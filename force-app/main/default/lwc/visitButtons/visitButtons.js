import { LightningElement, api } from 'lwc';
import { updateRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

// Fields
import CHECKIN_FIELD from '@salesforce/schema/CheckIn_CMV__Visit__c.CheckIn_CMV__Check_in_Date_Time__c';
import CHECKIN_DISTANCE from '@salesforce/schema/CheckIn_CMV__Visit__c.CheckIn_CMV__Check_in_Distance__c';
import ID_FIELD from '@salesforce/schema/CheckIn_CMV__Visit__c.Id';

export default class VisitCheckIn extends LightningElement {

    @api recordId;

    // Headless entry point
    @api async invoke() {
        await this.handleCheckIn();
    }

    //gps location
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

    //check in logic
    async handleCheckIn() {

        try {

            const location = await this.getCurrentLocation();
            const now = new Date().toISOString();

            const fields = {};
            fields[ID_FIELD.fieldApiName] = this.recordId;
            fields[CHECKIN_FIELD.fieldApiName] = now;
            fields[CHECKIN_DISTANCE.fieldApiName] = 0; // Always 0 at check-in

            // Set Check-In coordinates
            fields['CheckIn_CMV__Check_in_Coordinates__Latitude__s'] =
                Number(location.latitude.toFixed(6));

            fields['CheckIn_CMV__Check_in_Coordinates__Longitude__s'] =
                Number(location.longitude.toFixed(6));

            await updateRecord({ fields });

            this.showToast('Success', 'Checked In Successfully', 'success');

        } catch (error) {
            this.showToast('Error', error?.body?.message || error, 'error');
        }
    }

  //toast
    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({ title, message, variant })
        );
    }
}