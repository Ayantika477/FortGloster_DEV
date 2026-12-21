import { LightningElement, track } from 'lwc';

export default class DailyAttendanceUI extends LightningElement {

    // Not use this lwc

    /*@track currentTime;
    @track todayDate;
    @track elapsedTime = '00:00:00';

    startTime;
    timer;

    isNotStarted = true;
    isStarted = false;

    connectedCallback() {
        this.updateClock();
        setInterval(() => {
            this.updateClock();
        }, 1000);
    }

    updateClock() {
        const now = new Date();
        this.currentTime = now.toLocaleTimeString();
        this.todayDate = now.toDateString();
    }

    handleDayIn() {
        this.startTime = new Date();
        this.isNotStarted = false;
        this.isStarted = true;

        this.timer = setInterval(() => {
            this.updateDuration();
        }, 1000);
    }

    handleDayOut() {
        clearInterval(this.timer);
        this.isStarted = false;
    }

    updateDuration() {
        const now = new Date();
        const diff = now - this.startTime;

        const hrs = Math.floor(diff / 3600000);
        const mins = Math.floor((diff % 3600000) / 60000);
        const secs = Math.floor((diff % 60000) / 1000);

        this.elapsedTime =
            `${this.pad(hrs)}:${this.pad(mins)}:${this.pad(secs)}`;
    }

    pad(n) {
        return n < 10 ? '0' + n : n;
    }

    get progressStyle() {
        return `width: 60%`; // later dynamic
    }

    get statusText() {
        return this.isStarted ? 'OPEN' : 'NOT STARTED';
    }

    get statusClass() {
        return this.isStarted ? 'badge open' : 'badge closed';
    }*/
}