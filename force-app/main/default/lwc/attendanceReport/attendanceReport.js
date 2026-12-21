import { LightningElement, wire, track } from 'lwc';
import getLast30DaysLogs from '@salesforce/apex/DailyLogController.getLast30DaysLogs';
import LOGO_URL from '@salesforce/resourceUrl/fortGloster';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class AttendanceReport extends LightningElement {

    logoUrl = LOGO_URL;

    @track logs = [];

    @wire(getLast30DaysLogs)
    wiredLogs({ error, data }) {

        if (data) {

            this.logs = data.map(log => {

                const dayIn = log.Day_In_Time__c ? new Date(log.Day_In_Time__c) : null;
                const dayOut = log.Day_Out_Time__c ? new Date(log.Day_Out_Time__c) : null;

                // =========================
                // EFFECTIVE HOURS
                // =========================
                let hours = 0;
                let mins = 0;

                if (dayIn && dayOut) {
                    const diff = dayOut - dayIn;
                    hours = Math.floor(diff / 3600000);
                    mins = Math.floor((diff % 3600000) / 60000);
                }

                // =========================
                // ARRIVAL STATUS
                // =========================
                let isLate = false;

                if (dayIn) {
                    isLate = dayIn.getHours() >= 10 && dayIn.getMinutes() > 0;
                }

                // =========================
                // DISTANCE
                // =========================
                const totalKM = log.Total_KM__c || 0;

                // =========================
                // FORMAT DATE
                // =========================
                const formattedDate = log.Date__c
                    ? new Date(log.Date__c).toLocaleDateString('en-GB', {
                        weekday: 'short',
                        day: '2-digit',
                        month: 'short'
                    })
                    : '';

                return {
                    ...log,

                    formattedDate,

                    // Time display
                    dayInTime: dayIn ? dayIn.toLocaleTimeString() : '--',
                    dayOutTime: dayOut ? dayOut.toLocaleTimeString() : '--',

                    // Working hours
                    effectiveHours: `${hours}h ${mins}m`,

                    // Distance
                    totalKM: `${totalKM} `,

                    // Status
                    status: log.Status__c,

                    // Closed
                    isClosed: log.Status__c === 'Closed',
                    // Arrival
                    arrivalStatus: isLate ? 'Late' : 'On Time',
                    arrivalClass: isLate
                        ? 'slds-text-color_error'
                        : 'slds-text-color_success',

                    // Progress bar
                    visualStyle: `width: ${Math.min((hours / 12) * 100, 100)}%; background:#4BC0C0;`
                };
            });

        } else if (error) {
            console.error(error);
        }
    }

    get hasLogs() {
    return this.logs && this.logs.length > 0;
}

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({ title, message, variant })
        );
    }
}