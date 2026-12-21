import { LightningElement, api, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';

const FIELDS = [
'CheckIn_CMV__Visit__c.CheckIn_CMV__Check_in_Coordinates__Latitude__s',
'CheckIn_CMV__Visit__c.CheckIn_CMV__Check_in_Coordinates__Longitude__s'
];

export default class VisitCheckinButton extends LightningElement {

    @api recordId;

    showButton = false;
    showModal = false;

    @wire(getRecord, { recordId: '$recordId', fields: FIELDS })
    visitRecord({ data, error }) {

        if (data) {

            const lat = data.fields.CheckIn_CMV__Check_in_Coordinates__Latitude__s.value;
            const lon = data.fields.CheckIn_CMV__Check_in_Coordinates__Longitude__s.value;

            if (!lat && !lon) {
                this.showButton = true;
            }

        } else if (error) {
            console.error('Error loading visit record', error);
        }
    }

    openModal() {
        this.showModal = true;
    }

}