import { LightningElement, api, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';

const FIELDS = [
    'Opportunity.Costing_Start_Time__c',
    'Opportunity.Quote_Created_Time__c',
    'Opportunity.Tech_Team_Tat_Start__c',
    'Opportunity.Tech_Team_Tat_End__c'
];

export default class OpportunityTatForMTSandMTO extends LightningElement {

    @api recordId;

    startTime;
    endTime;
    techStart;
    techEnd;
    costingEnd;

    days = '00';
    hours = '00';
    minutes = '00';
    seconds = '00';

    timer;

    // @wire(getRecord, { recordId: '$recordId', fields: FIELDS })
    // wiredOpportunity({ error, data }) {

    //     if (data) {

    //         this.startTime =
    //             data.fields.Costing_Start_Time__c.value;

    //         this.endTime =
    //             data.fields.Tech_Team_Tat_End__c.value;

    //         this.startTimer();
    //     }
    // }

        @wire(getRecord, { recordId: '$recordId', fields: FIELDS })
          wiredOpportunity({ error, data }) {
        if (data) {
            this.startTime  = data.fields.Costing_Start_Time__c.value;
            this.costingEnd = data.fields.Quote_Created_Time__c.value;
            this.techStart  = data.fields.Tech_Team_Tat_Start__c.value;
            this.techEnd    = data.fields.Tech_Team_Tat_End__c.value;

            // endTime is set only when both phases are complete
            this.endTime = (this.costingEnd && this.techEnd)
                ? this.techEnd
                : null;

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

    // startTimer() {

    //     if (!this.startTime) {
    //         return;
    //     }

    //     if (this.timer) {
    //         clearInterval(this.timer);
    //     }

    //     this.timer = setInterval(() => {

    //         const start = new Date(this.startTime);

    //         const end = this.endTime
    //             ? new Date(this.endTime)
    //             : new Date();

    //         let diff = Math.floor((end - start) / 1000);

    //         const days = Math.floor(diff / (24 * 3600));
    //         diff %= (24 * 3600);

    //         const hours = Math.floor(diff / 3600);
    //         diff %= 3600;

    //         const minutes = Math.floor(diff / 60);

    //         const seconds = diff % 60;

    //         this.days = this.format(days);
    //         this.hours = this.format(hours);
    //         this.minutes = this.format(minutes);
    //         this.seconds = this.format(seconds);

    //     }, 1000);
    // }

        startTimer() {
        if (!this.startTime) return;

        if (this.timer) {
            clearInterval(this.timer);
        }

        this.timer = setInterval(() => {
            const now = new Date();

            // Costing duration: Costing_Start_Time__c → Quote_Created_Time__c
            const costingStartMs = new Date(this.startTime).getTime();
            const costingEndMs   = this.costingEnd
                ? new Date(this.costingEnd).getTime()
                : now.getTime();
            const costingSeconds = Math.max(0, Math.floor((costingEndMs - costingStartMs) / 1000));

            // Tech duration: Tech_Team_Tat_Start__c → Tech_Team_Tat_End__c
            let techSeconds = 0;
            if (this.techStart) {
                const techStartMs = new Date(this.techStart).getTime();
                const techEndMs   = this.techEnd
                    ? new Date(this.techEnd).getTime()
                    : now.getTime();
                techSeconds = Math.max(0, Math.floor((techEndMs - techStartMs) / 1000));
            }

            // Total = sum of both durations
            let diff = costingSeconds + techSeconds;

            const days    = Math.floor(diff / (24 * 3600));
            diff %= (24 * 3600);

            const hours   = Math.floor(diff / 3600);
            diff %= 3600;

            const minutes = Math.floor(diff / 60);
            const seconds = diff % 60;

            this.days    = this.format(days);
            this.hours   = this.format(hours);
            this.minutes = this.format(minutes);
            this.seconds = this.format(seconds);

               // stop ticking once both phases are complete
    if (this.costingEnd && this.techEnd) {
        clearInterval(this.timer);
    }

        }, 1000);
    }

    format(value) {
        return value < 10 ? '0' + value : value;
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