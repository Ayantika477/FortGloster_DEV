import { LightningElement, track } from 'lwc';
import getTodayLog from '@salesforce/apex/DailyLogController.getTodayLog';
import createDayIn from '@salesforce/apex/DailyLogController.createDayIn';
import updateDayOut from '@salesforce/apex/DailyLogController.updateDayOut';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import validateDayOut from '@salesforce/apex/DailyLogController.validateDayOut';
import { RefreshEvent } from 'lightning/refresh';
// import getTodayTotalKm from '@salesforce/apex/DailyLogController.getTodayTotalKm';

export default class DailyLogTracker extends LightningElement {

    @track currentTime;
    @track duration = '00:00:00';
    @track totalDuration;
    @track totalKm;

    logRecord;
    timerInterval;
    clockInterval;
    @track isLoading = false;

    connectedCallback() {
        this.startClock();
        this.loadTodayLog();
    }

    disconnectedCallback() {
        clearInterval(this.timerInterval);
        clearInterval(this.clockInterval);
    }

    startClock() {
        this.clockInterval = setInterval(() => {
            this.currentTime = new Date().toLocaleTimeString();
        }, 1000);
    }

    // get showDayIn() {
    //     return !this.logRecord;
    // }
    get showDayIn() {
        return !this.logRecord && !this.isRestrictedTime;
    }

    get showDayOut() {
        return this.logRecord && this.logRecord.Status__c === 'Open';
    }

    get isDayIn() {
        return this.logRecord && this.logRecord.Status__c === 'Open';
    }

    async loadTodayLog() {
        try {
            const result = await getTodayLog();
            console.log('Today Log:', result);


            if (!result) {
                this.logRecord = null;
                return;
            }

            this.logRecord = result;


            if (result.Status__c === 'Open') {
                this.startTimer(result.Day_In_Time__c);
            }

            if (result.Status__c === 'Closed') {
                this.calculateSummary(result);
            }
            console.log('Page Result:', result);

        } catch (error) {
            console.error(error);
        }
    }

    getPosition() {
        return new Promise((resolve, reject) => {
            navigator.geolocation.getCurrentPosition(
                resolve,
                reject,
                { timeout: 10000, maximumAge: 0, enableHighAccuracy: true }
            );
        });
    }

    async handleDayIn() {
        this.isLoading = true;
        try {
            // Now properly awaited with error handling
            const position = await this.getPosition();

            const result = await createDayIn({
                lat: position.coords.latitude,
                lon: position.coords.longitude
            });

            this.logRecord = result;
            this.startTimer(result.Day_In_Time__c);
            this.showToast('Success', 'Day In recorded', 'success');
            this.dispatchEvent(new RefreshEvent());
            window.location.reload();

        } catch (error) {
            // Handles BOTH geolocation errors AND Apex errors
            let message = 'Something went wrong';

            if (error.code) {
                // GeolocationPositionError codes
                const geoErrors = {
                    1: 'Location permission denied. Please allow location access.',
                    2: 'Location unavailable. Please check GPS signal.',
                    3: 'Location request timed out. Please try again.'
                };
                message = geoErrors[error.code] || 'Location error occurred';
            } else {
                message = error?.body?.message || error?.message || message;
            }

            this.showToast('Error', message, 'error');

        } finally {
            this.isLoading = false;
        }
    }

    /*
    async handleDayIn() {

        this.isLoading = true;

        navigator.geolocation.getCurrentPosition(async position => {

            try {
                const result = await createDayIn({
                    lat: position.coords.latitude,
                    lon: position.coords.longitude
                });

                this.logRecord = result;
                this.startTimer(result.Day_In_Time__c);

                this.showToast('Success', 'Day In recorded', 'success');
                //refresh to show updated record in report
                this.dispatchEvent(new RefreshEvent());
                //this.handleCancel();

                window.location.reload();

            } catch (error) {
                const message = error?.body?.message || error?.message || 'Something went wrong';
                this.showToast('Error', message, 'error');

            } finally {
                this.isLoading = false;
            }

        });
    }
    */

    /*
    async handleDayOut() {

        this.isLoading = true;

        try {
            const validation = await validateDayOut();

            if (!validation.allow && validation.type === 'ACTIVE_VISIT') {
                this.showToast('Error', validation.message, 'error');
                this.isLoading = false;
                return;
            }

            if (validation.type === 'PENDING_VISIT') {
                const confirmProceed = confirm(validation.message);
                if (!confirmProceed) {
                    this.isLoading = false;
                    return;
                }
            }

            navigator.geolocation.getCurrentPosition(
                async position => {
                    try {
                        const result = await updateDayOut({
                            recordId: this.logRecord.Id,
                            lat: position.coords.latitude,
                            lon: position.coords.longitude
                        });

                        this.logRecord = result;

                        clearInterval(this.timerInterval);

                        console.log('Page Result:', result);
                        this.calculateSummary(result);

                        this.showToast('Success', 'Day Out recorded', 'success');

                        // window.location.reload();
                        // await this.loadTodayLog();
                        window.location.reload();

                    } catch (error) {
                        const message = error?.body?.message || error?.message;
                        this.showToast('Error', message, 'error');
                    } finally {
                        this.isLoading = false; // correct place
                    }
                },
                error => {
                    this.isLoading = false;
                    this.showToast('Error', 'Location access denied or unavailable', 'error');
                }
            );
        } catch (error) {
            this.showToast('Error', error?.body?.message || error, 'error');
            this.isLoading = false;
        }
    }
    */

    async handleDayOut() {
        this.isLoading = true;

        try {
            const validation = await validateDayOut();

            if (!validation.allow && validation.type === 'ACTIVE_VISIT') {
                this.showToast('Error', validation.message, 'error');
                return; // finally handles isLoading
            }

            if (validation.type === 'PENDING_VISIT') {
                const confirmProceed = confirm(validation.message);
                if (!confirmProceed) return; // finally handles isLoading
            }

            // Properly awaited — same pattern as handleDayIn
            const position = await this.getPosition();

            const result = await updateDayOut({
                recordId: this.logRecord.Id,
                lat: position.coords.latitude,
                lon: position.coords.longitude
            });

            this.logRecord = result;
            clearInterval(this.timerInterval);
            this.calculateSummary(result);
            this.showToast('Success', 'Day Out recorded', 'success');
            window.location.reload();

        } catch (error) {
            let message = 'Something went wrong';

            if (error.code) {
                const geoErrors = {
                    1: 'Location permission denied. Please allow location access.',
                    2: 'Location unavailable. Please check GPS signal.',
                    3: 'Location request timed out. Please try again.'
                };
                message = geoErrors[error.code] || 'Location error occurred';
            } else {
                message = error?.body?.message || error?.message || message;
            }

            this.showToast('Error', message, 'error');

        } finally {
            this.isLoading = false; // ALWAYS runs no matter what
        }
    }


    startTimer(startTime) {
        const start = new Date(startTime);

        this.timerInterval = setInterval(() => {
            const diff = new Date() - start;

            const hrs = Math.floor(diff / 3600000);
            const mins = Math.floor((diff % 3600000) / 60000);
            const secs = Math.floor((diff % 60000) / 1000);

            this.duration =
                `${String(hrs).padStart(2, '0')}:` +
                `${String(mins).padStart(2, '0')}:` +
                `${String(secs).padStart(2, '0')}`;

        }, 1000);
    }

    async calculateSummary(record) {

        if (!record.Day_Out_Time__c) return;

        if (record.Total_KM__c) {
            this.totalKm = record.Total_KM__c;
        }

        const start = new Date(record.Day_In_Time__c);
        const end = new Date(record.Day_Out_Time__c);

        const diff = end - start;

        const hrs = Math.floor(diff / 3600000);
        const mins = Math.floor((diff % 3600000) / 60000);
        const secs = Math.floor((diff % 60000) / 1000);

        this.totalDuration = `${hrs}h ${mins}m ${secs}s`;
    }


    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({ title, message, variant })
        );
    }
    // Add this getter inside your LWC class
    get greeting() {
        const hour = new Date().getHours();
        if (hour < 12) return 'Good Morning';
        if (hour < 17) return 'Good Afternoon';
        return 'Good Evening';
    }

    // Add this getter inside your LWC class
    get isRestrictedTime() {
        const now = new Date();
        const hour = now.getHours();
        const min = now.getMinutes();

        // 10:05 PM → 11:59 PM
        const nightStart = (hour > 22) || (hour === 22 && min >= 5);

        // 12:00 AM → 4:59 AM
        const earlyMorning = hour < 5;

        return nightStart || earlyMorning;
    }

    get showRestrictedMessage() {
        return !this.logRecord && this.isRestrictedTime;
    }
}