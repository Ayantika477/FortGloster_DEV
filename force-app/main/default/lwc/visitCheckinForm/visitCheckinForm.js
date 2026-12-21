import { LightningElement, api } from 'lwc';
import { updateRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import { RefreshEvent } from 'lightning/refresh';
import CHECKIN_FIELD from '@salesforce/schema/CheckIn_CMV__Visit__c.CheckIn_CMV__Check_in_Date_Time__c';
import CHECKIN_DISTANCE from '@salesforce/schema/CheckIn_CMV__Visit__c.CheckIn_CMV__Check_in_Distance__c';
import COMMENTS from '@salesforce/schema/CheckIn_CMV__Visit__c.CheckIn_CMV__Check_in_Comments__c';
import ID_FIELD from '@salesforce/schema/CheckIn_CMV__Visit__c.Id';

import checkPreviousVisit from '@salesforce/apex/VisitCheckoutController.checkPreviousVisit';
import getDistanceFromLastVisit from '@salesforce/apex/GoogleRoadsController.getDistanceFromLastVisit';

export default class VisitCheckinForm extends NavigationMixin(LightningElement) {

    @api recordId;
    comments = '';
    isLoading = false;
    location;

    latitude;
    longitude;
    checkInDateTime = new Date().toISOString().slice(0, 16);


    handleCommentsChange(event) {
        this.comments = event.target.value;
    }


    async handleGetLocation() {
        this.isLoading = true;
        try {
            this.location = await this.getCurrentLocation();
            this.latitude = this.location.latitude;
            this.longitude = this.location.longitude;
            console.log('Loacation: ', this.location);
            this.showToast('Success', 'Location fetched successfully', 'info');
        } catch (error) {
            this.showToast('Error', error, 'error');
        } finally {
            this.isLoading = false;
        }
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


    async handleCheckIn() {

        if (this.isLoading) return;
        this.isLoading = true;

        try {

            //  Validate active visit
            const validation = await checkPreviousVisit();

            if (!validation.allowCheckIn) {
                this.showToast('Error', 'Complete previous visit first', 'error');
                return;
            }

            console.log('Validation: ', validation);

            // Get current location
            let location = this.location;

            //const location = await this.getCurrentLocation();

            if (!this.location) {
                this.showToast('Error', 'Unable to get current location', 'error');
                return;
            } else {
                this.showToast('Success', 'Location fetched successfully', 'info');
                console.log('Location: ', location);
            }

            const now = new Date().toISOString();

            let result = await getDistanceFromLastVisit({
                visitId: this.recordId,
                lat: location.latitude,
                lon: location.longitude
            });

            console.log('Distance KM:', result.distanceKm);
            console.log('Duration:', result.durationText);

            console.log('FULL RESULT:', JSON.stringify(result));

            console.log('Distance KM:', result?.distanceKm);
            console.log('Duration:', result?.durationText);



            let distanceKm = result?.distanceKm || '0 km';
            let duration = result?.durationText || '0 mins';
            const fields = {};
            fields[ID_FIELD.fieldApiName] = this.recordId;
            fields[CHECKIN_FIELD.fieldApiName] = now;
            // fields[CHECKIN_DISTANCE.fieldApiName] = distance;
            fields[COMMENTS.fieldApiName] = this.comments;
            fields['CheckIn_Distance_KM__c'] = distanceKm;
            fields['CheckIn_Duration__c'] = duration;

            fields['CheckIn_CMV__Check_in_Coordinates__Latitude__s'] =
                Number(location.latitude.toFixed(6));

            fields['CheckIn_CMV__Check_in_Coordinates__Longitude__s'] =
                Number(location.longitude.toFixed(6));

            console.log('Fields: ', fields);

            await updateRecord({ fields });

            this.showToast('Success', 'Checked In Successfully', 'success');

            this.dispatchEvent(new RefreshEvent());
            this.handleCancel();

        } catch (error) {
            this.showToast('Error', error?.body?.message || error, 'error');
        } finally {
            this.isLoading = false;
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({ title, message, variant })
        );
    }

    // Close Modal
    handleCancel() {
        this.dispatchEvent(new CustomEvent('close'));
    }
}