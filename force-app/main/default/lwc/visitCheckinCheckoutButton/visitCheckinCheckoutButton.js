// import { LightningElement, api, wire } from 'lwc';
// import { getRecord, getFieldValue } from 'lightning/uiRecordApi';

// import CHECKIN from '@salesforce/schema/CheckIn_CMV__Visit__c.CheckIn_CMV__Check_in_Date_Time__c';
// import CHECKOUT from '@salesforce/schema/CheckIn_CMV__Visit__c.CheckIn_CMV__Check_out_Date_Time__c';

// const FIELDS = [CHECKIN, CHECKOUT];

// export default class VisitCheckinCheckoutButton extends LightningElement {

//     @api recordId;

//     showCheckin = false;
//     showCheckout = false;
//     showCheckinModal = false;
//     showCheckoutModal = false;

//     @wire(getRecord, { recordId: '$recordId', fields: FIELDS })
//     visitRecord({ data, error }) {

//         if (data) {

//             const checkin = getFieldValue(data, CHECKIN);
//             const checkout = getFieldValue(data, CHECKOUT);

//             console.log('checkin', checkin);
//             console.log('checkout', checkout);

//             // CASE 1: No checkin & checkout
//             if (!checkin && !checkout) {
//                 this.showCheckin = true;
//                 this.showCheckout = false;
//             }

//             // CASE 2: Checkin exists but checkout not
//             else if (checkin && !checkout) {
//                 this.showCheckin = false;
//                 this.showCheckout = true;
//             }

//             // CASE 3: Both exist
//             else {
//                 this.showCheckin = false;
//                 this.showCheckout = false;
//             }
//         }

//         if (error) {
//             console.error(error);
//         }
//     }

//     openCheckin() {
//         this.showCheckinModal = true;
//     }

//     openCheckout() {
//         this.showCheckoutModal = true;
//     }
// }

import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';

import hasOpenVisit from '@salesforce/apex/VisitVisibilityController.hasOpenVisit';

import CHECKIN from '@salesforce/schema/CheckIn_CMV__Visit__c.CheckIn_CMV__Check_in_Date_Time__c';
import CHECKOUT from '@salesforce/schema/CheckIn_CMV__Visit__c.CheckIn_CMV__Check_out_Date_Time__c';

const FIELDS = [CHECKIN, CHECKOUT];

export default class VisitCheckinCheckoutButton extends LightningElement {

    @api recordId;

    showCheckin = false;
    showCheckout = false;
    showCheckinModal = false;
    showCheckoutModal = false;

    visitData;
    openVisitExists = false;

    @wire(getRecord, { recordId: '$recordId', fields: FIELDS })
    visitRecord({ data, error }) {

        if (data) {
            this.visitData = data;
            this.evaluateVisibility();
        }

        if (error) {
            console.error(error);
        }
    }

    connectedCallback() {
        this.checkOpenVisit();
    }

    checkOpenVisit() {
        hasOpenVisit()
            .then(result => {
                this.openVisitExists = result;
                this.evaluateVisibility();
            })
            .catch(error => {
                console.error('Error checking open visit', error);
            });
    }

    evaluateVisibility() {

        if (!this.visitData) return;

        const checkin = getFieldValue(this.visitData, CHECKIN);
        const checkout = getFieldValue(this.visitData, CHECKOUT);

        // CASE 1: No checkin & checkout
        if (!checkin && !checkout) {

            // Only allow check-in if NO other active visit
            if (!this.openVisitExists) {
                this.showCheckin = true;
            } else {
                this.showCheckin = false;
            }

            this.showCheckout = false;
        }

        // CASE 2: Checkin exists but checkout not
        else if (checkin && !checkout) {
            this.showCheckin = false;
            this.showCheckout = true;
        }

        // CASE 3: Completed
        else {
            this.showCheckin = false;
            this.showCheckout = false;
        }
    }

    openCheckin() {
        this.showCheckinModal = true;
        if (this.openVisitExists) {
            alert('Please complete previous visit first');
            return;
        }
    }

    openCheckout() {
        this.showCheckoutModal = true;
    }
    handleCloseModal() {
        this.showCheckinModal = false;
        this.showCheckoutModal = false;
    }
}