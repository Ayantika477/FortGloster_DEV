import { LightningElement, api, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';

const FIELDS = [
    'Opportunity.Costing_Start_Time__c',
    'Opportunity.Quote_Created_Time__c'
];

export default class OpportunityTatForMTO extends LightningElement {

    @api recordId;

    startTime;
    endTime;

    days = '00';
    hours = '00';
    minutes = '00';
    seconds = '00';

    timer;

    @wire(getRecord, { recordId: '$recordId', fields: FIELDS })
    wiredOpportunity({ error, data }) {

        if (data) {

            this.startTime =
                data.fields.Costing_Start_Time__c.value;

            this.endTime =
                data.fields.Quote_Created_Time__c.value;

            this.startTimer();
        }
    }

    connectedCallback() {

        this.startTimer();
    }

    disconnectedCallback() {

        if (this.timer) {
            clearInterval(this.timer);
        }
    }

    startTimer() {

        if (!this.startTime) {
            return;
        }

        if (this.timer) {
            clearInterval(this.timer);
        }

        this.timer = setInterval(() => {

            const start = new Date(this.startTime);

            const end = this.endTime
                ? new Date(this.endTime)
                : new Date();

            let diff = Math.floor((end - start) / 1000);

            const days = Math.floor(diff / (24 * 3600));
            diff %= (24 * 3600);

            const hours = Math.floor(diff / 3600);
            diff %= 3600;

            const minutes = Math.floor(diff / 60);

            const seconds = diff % 60;

            this.days = this.format(days);
            this.hours = this.format(hours);
            this.minutes = this.format(minutes);
            this.seconds = this.format(seconds);

        }, 1000);
    }

    format(value) {

        return value < 10
            ? '0' + value
            : value;
    }

    get formattedStart() {

        return this.startTime
            ? new Date(this.startTime).toLocaleString()
            : 'Not Started';
    }

    get formattedEnd() {

        if (!this.startTime) {
            return 'Not Started';
        }

        return this.endTime
            ? new Date(this.endTime).toLocaleString()
            : 'In Progress';
    }

    get statusText() {

        if (!this.startTime) {
            return '⏸ NOT STARTED';
        }

        return this.endTime
            ? '✔ COMPLETED'
            : '⏱ RUNNING';
    }

    get statusClass() {

        if (!this.startTime) {
            return 'status not-started';
        }

        return this.endTime
            ? 'status completed'
            : 'status running';
    }
}