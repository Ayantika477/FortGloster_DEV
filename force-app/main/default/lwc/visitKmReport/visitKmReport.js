import { LightningElement, track } from 'lwc';
import getVisitData from '@salesforce/apex/VisitKmReportController.getVisitData';
import saveAdjustedKm from '@salesforce/apex/VisitKmReportController.saveAdjustedKm';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class VisitKmReport extends LightningElement {

    @track data = [];
    draftValues = [];

    startDate;
    endDate;

    totalActualKm = 0;
    totalAdjustedKm = 0;
    deviation = 0;

    showSubmit = true;
    showManagerApproval = false;
    @track noData = false;

    columns = [

        {
            label: 'Visit Name',
            fieldName: 'visitUrl',
            type: 'url',
            typeAttributes: {
                label: { fieldName: 'visitName' },
                target: '_blank'
            }
        },

        {
            label: 'User Name',
            fieldName: 'userName'
        },

        {
            label: 'Visit Check In',
            fieldName: 'checkIn',
            type: 'date'
        },

        {
            label: 'Visit Check Out',
            fieldName: 'checkOut',
            type: 'date'
        },

        {
            label: 'System KM',
            fieldName: 'actualKm',
            type: 'number'
        },

        {
            label: 'Adjusted KM',
            fieldName: 'adjustedKm',
            editable: true,
            type: 'number'
        }

    ];


    connectedCallback() {

        let today = new Date().toISOString().slice(0, 10);

        this.startDate = today;
        this.endDate = today;

        this.loadData();

    }


    loadData() {

        getVisitData({
            startDate: this.startDate,
            endDate: this.endDate
        })
            .then(result => {

                console.log('Data received from Apex:', JSON.stringify(result));

                if (result && result.length > 0) {

                    this.noData = false;

                    this.data = result.map(row => {
                        return {
                            ...row,
                            visitUrl: '/' + row.visitId
                        };
                    });

                    this.calculateTotals();

                } else {

                    this.data = [];
                    this.noData = true;

                    this.totalActualKm = 0;
                    this.totalAdjustedKm = 0;
                    this.deviation = 0;
                }

            })
            .catch(error => {
                console.error('Error loading visit data', error);
            });

    }


    handleStartDate(event) {
        this.startDate = event.target.value;
        if (this.validateDates()) {
            this.loadData();
        }
    }



    handleEndDate(event) {
        this.endDate = event.target.value;
        if (this.validateDates()) {
            this.loadData();
        }
    }


    validateDates() {
        const inputs = this.template.querySelectorAll('lightning-input');
        let startInput;
        let endInput;

        inputs.forEach(input => {
            if (input.label === 'Start Date') {
                startInput = input;
            }
            if (input.label === 'End Date') {
                endInput = input;
            }
        });

        if (!startInput || !endInput) {
            return false;
        }

        if (this.startDate && this.endDate && this.endDate < this.startDate) {
            endInput.setCustomValidity('End Date cannot be earlier than Start Date');
            endInput.reportValidity();
            return false;
        }

        endInput.setCustomValidity('');
        endInput.reportValidity();

        return true;
    }


    handleSave(event) {

        const drafts = event.detail.draftValues;

        console.log('Draft values received from datatable:', JSON.stringify(drafts));

        const updates = drafts.map(draft => {
            return {
                visitId: draft.visitId,
                adjustedKm: Number(draft.adjustedKm)
            };
        });

        console.log('Data sent to Apex:', JSON.stringify(updates));

        saveAdjustedKm({ visits: updates })

            .then(result => {

                console.log('Save successful. Apex response:', result);

                this.draftValues = [];

                drafts.forEach(draft => {
                    const row = this.data.find(r => r.visitId === draft.visitId);

                    if (row) {
                        row.adjustedKm = draft.adjustedKm;
                    }
                });

                this.calculateTotals();

            })

            .catch(error => {

                console.error('Error while saving Adjusted KM:', JSON.stringify(error));

            });

    }


    calculateTotals() {

        let actual = 0;
        let adjusted = 0;

        this.data.forEach(row => {

            actual += Number(row.actualKm || 0);
            adjusted += Number(row.adjustedKm || 0);

        });

        this.totalActualKm = actual.toFixed(2);
        this.totalAdjustedKm = adjusted.toFixed(2);

        this.calculateDeviation();

    }


    calculateDeviation() {

        let diff = this.totalAdjustedKm - this.totalActualKm;

        if (this.totalActualKm == 0) {

            this.deviation = 0;
            return;

        }

        this.deviation = ((diff / this.totalActualKm) * 100).toFixed(2);

        if (this.deviation > 10) {

            this.showSubmit = false;
            this.showManagerApproval = true;

        } else {

            this.showSubmit = true;
            this.showManagerApproval = false;

        }

    }


    handleSubmit() {
        this.showToast('Success', ' Start integration with HRMS System', 'success');
    }

    handleManagerSubmit() {
        this.showToast('Success', 'Visit KM data submitted for manager approval.', 'success');
    }
    // Toast message utility
    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({ title, message, variant })
        );
    }

}