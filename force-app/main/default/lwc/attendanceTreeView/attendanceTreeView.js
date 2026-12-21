/**
 * ------------------------------------------------------------
 * LWC: AttendanceTreeView
 * ------------------------------------------------------------
 * Description:
 * - Displays Daily Logs with related Visits in a tree structure.
 * - Handles real-time calculation of Effective Adjusted KM and deviation.
 * - Controls submission and approval routing based on deviation threshold.
 * - Enforces strict inline editing validation (Today only, System KM > 0).
 * ------------------------------------------------------------
 * @Author - Pratik Mondal
 */

import { LightningElement, track } from 'lwc';
import getLogs from '@salesforce/apex/AttendanceTreeController.getLogs';
import updateAdjustedKM from '@salesforce/apex/AttendanceTreeController.updateAdjustedKM';
import DEVIATION_PERCENT from '@salesforce/label/c.Deviation_percentage';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
//import submitLogs from '@salesforce/apex/AttendanceTreeController.submitLogs';
import submitForApproval from '@salesforce/apex/AttendanceTreeController.submitForApproval';
import updateDeviation from '@salesforce/apex/AttendanceTreeController.updateDeviation';
import isAllowedUser from '@salesforce/apex/AttendanceTreeController.isAllowedUser';

export default class AttendanceTreeView extends LightningElement {

    // ------------------ UI STATE ------------------
    @track data = [];              
    @track draftValues = [];       
    @track showFooter = false;     
    @track showApprovalButton = false; 
    @track showMainButton = false; 
    @track noData = false;  
    @track isAllowedProfile = false;       

    // ------------------ FILTER STATE ------------------
    startDate;
    endDate;
    searchKey = '';
    delayTimeout;

    threshold = parseFloat(DEVIATION_PERCENT) || 0;

    /**
     * Initializes component lifecycle:
     * - Sets default date filters to today.
     * - Verifies user profile permissions before loading data.
     */
    async connectedCallback() {
        let today = new Date().toISOString().slice(0, 10);
        this.startDate = today;
        this.endDate = today;

        try {
            this.isAllowedProfile = await isAllowedUser();
        } catch (error) {
            console.error('Error checking profile allowed status', error);
        } finally {
            this.loadData();
        }
    }

    /**
     * Debounces search inputs to optimize performance:
     * - Prevents excessive Apex calls while user is typing.
     * - Triggers data fetch after a 300ms pause.
     */
    triggerSearch() {
        clearTimeout(this.delayTimeout);
        this.delayTimeout = setTimeout(() => {
            this.loadData();
        }, 300);
    }

    /**
     * Captures start date input changes:
     * - Updates the state variable.
     * - Triggers the debounced search function.
     */
    handleStartDate(e) {
        this.startDate = e.target.value;
        this.triggerSearch();
    }

    /**
     * Captures and validates end date input changes:
     * - Ensures end date is not logically prior to start date.
     * - Shows validity error or proceeds to fetch data.
     */
    handleEndDate(e) {
        this.endDate = e.target.value;
        if (this.startDate && this.endDate && this.endDate < this.startDate) {
            e.target.setCustomValidity('End Date cannot be earlier than Start Date');
            e.target.reportValidity();
            return;
        }
        e.target.setCustomValidity('');
        e.target.reportValidity();
        this.triggerSearch();
    }

    /**
     * Captures text search input changes:
     * - Updates the keyword state variable.
     * - Triggers the debounced search function.
     */
    handleSearch(e) {
        this.searchKey = e.target.value;
        this.triggerSearch();
    }

    /**
     * Fetches Daily Logs from Salesforce:
     * - Passes current filter states to the Apex controller.
     * - Formats successful responses and updates UI button visibility.
     */
    loadData() {
        getLogs({
            startDate: this.startDate,
            endDate: this.endDate,
            searchKey: this.searchKey
        })
        .then(result => {
            if (result && result.length > 0) {
                this.data = this.formatData(result);
                this.noData = false;
            } else {
                this.data = [];
                this.noData = true;
            }
            this.evaluateApproval();
            this.evaluateMainButton();
        })
        .catch(error => {
            this.showToast('Error', error.body?.message || 'Error loading data', 'error');
        });
    }

    /**
     * Processes raw Apex data for UI consumption:
     * - Applies inline editability rules based on current date.
     * - Triggers calculation helper to set effective KM and deviation.
     */
   formatData(logs) {
        const todayStr = new Date().toLocaleDateString('en-CA');  

        return logs.map(log => {
            let systemKm = this.extractNumber(log.Total_KM__c);
            let dayOutKm = this.extractNumber(log.Day_Out_KM__c); 
             
            //check approval field is blank or not
            let isApprovalBlank = (!log.Approval_Status__c || log.Approval_Status__c === '--');

            
            let visits = (log.Visits__r || []).map(v => {
                
                let isOfficeVisit = (v.Type__c === 'Office Visit');
                
                return {
                    visitId: v.Id,
                    Name: v.Name,
                    date: v.Visit_Date__c,
                    type: v.Type__c, 
                    isOfficeVisit: isOfficeVisit, // Passed so calculateTotals can see it!
                    account: v.CheckIn_CMV__Account__r?.Name || '--',
                    checkInKm: v.CheckIn_Distance_KM__c || '--',
                    checkInKmNum: this.extractNumber(v.CheckIn_Distance_KM__c), 
                    adjustedKm: Number(v.Adjusted_KM__c) || 0,
                    isEditing: false,
                    isEditable: (v.Visit_Date__c === todayStr) && (systemKm > 0) && isApprovalBlank && !isOfficeVisit
                };
            });

            let { effectiveAdjustedKm, deviation } = this.calculateTotals(systemKm, dayOutKm, visits);

            return {
                id: log.Id,
                name: log.Name,
                ownerName: log.Owner?.Name || '--',
                hasVisits: visits.length > 0,
                arrow: visits.length > 0 ? '▶' : '',
                expanded: false,
                rowClass: visits.length > 0 ? 'clickable' : '',
                submitStatus: log.Submit__c,
                approvalStatus: log.Approval_Status__c || '--',
                account: '--', 
                date: log.Date__c,
                totalKmDisplay: log.Total_KM__c || 0, 
                totalKm: systemKm, 
                dayOutKm: dayOutKm,
                status: log.Status__c,
                visits,
                totalActualKm: systemKm.toFixed(2),
                totalAdjustedKm: effectiveAdjustedKm.toFixed(2), 
                deviation: deviation.toFixed(2),
                checkInKm: '--',
                updatedTotalKm: log.Approval_Status__c === 'Approved' ? (Number(log.Updated_Total_KM__c) || 0).toFixed(2) : '--',
                showApproval: deviation > this.threshold,
                showSubmit: deviation <= this.threshold
            };
        });
    }

 /**
     * Cleans string inputs to extract pure numbers and standardizes units to KM:
     * - Removes characters to prevent math errors.
     * - Detects "m" vs "km". Converts meters (e.g., "500 m") to kilometers (0.5).
     * - Returns 0 if the value is missing or invalid.
     */
    extractNumber(value) {
        if (!value) return 0;
        
        let strValue = String(value).toLowerCase();
        let num = Number(strValue.replace(/[^\d.]/g, '')) || 0;
        
        if (strValue.includes('m') && !strValue.includes('km')) {
            return num / 1000;
        }
        
        return num; // Default assumes it is already KM
    }

    /**
     * Executes core mathematical logic for a row:
     * - Calculates Effective Adjusted KM utilizing fallbacks (Adjusted vs Check-In).
     * - Returns the computed deviation percentage against standard logic.
     */
    calculateTotals(systemKm, dayOutKm, visits) {
        let totalVisitKm = visits.reduce((sum, v) => {

            if (v.isOfficeVisit) {
                return sum + 0;
            }
            let effectiveVisitKm = (v.adjustedKm && v.adjustedKm > 0) ? v.adjustedKm : v.checkInKmNum;
            return sum + effectiveVisitKm;
        }, 0);

        let effectiveAdjustedKm = totalVisitKm + dayOutKm;

        let deviation = systemKm > 0 
            ? (Math.abs(effectiveAdjustedKm - systemKm) / systemKm) * 100
            : 0;

        return { effectiveAdjustedKm, deviation };
    }

    /**
     * Controls visibility of the main action button:
     * - Enforces business rules (Profile, Single Record, Status, Valid KM).
     * - Hides button if any compliance check fails.
     */
    evaluateMainButton() {

         // only admiin and sales profile can check
        if (!this.isAllowedProfile) {
            this.showMainButton = false;
            return;
        }   
        
        // multiple logs
        if (this.data.length !== 1) {
            this.showMainButton = false;
            return;
        }

        const log = this.data[0];
        
        // no visits & already submitted or Approved or rejected &  TOTAL KM = 0
        if (!log.hasVisits || 
            //log.submitStatus || 
            (log.approvalStatus && log.approvalStatus !== '--') || 
            (!log.totalKm || Number(log.totalKm) === 0)) {
            
            this.showMainButton = false;
            return;
        }

        this.showMainButton = true;
    }

    /**
     * Handles UI accordion functionality:
     * - Expands or collapses child visits for a selected Daily Log.
     * - Flips the arrow indicator dynamically.
     */
    toggleRow(event) {
        const id = event.currentTarget.dataset.id;
        this.data = this.data.map(row => {
            if (row.id === id && row.hasVisits) {
                row.expanded = !row.expanded;
                row.arrow = row.expanded ? '▼' : '▶';
            }
            return { ...row };
        });
    }

    /**
     * Activates inline editing mode for a specific cell:
     * - Sets the target visit's isEditing flag to true.
     * - Triggers a UI re-render to display the input field.
     */
    enableEdit(event) {
        const id = event.currentTarget.dataset.id;
        this.data.forEach(log => {
            log.visits.forEach(v => {
                if (v.visitId === id) {
                    v.isEditing = true;
                }
            });
        });
        this.data = [...this.data];
    }

    /**
     * Captures real-time changes to Adjusted KM input:
     * - Queues modifications in draftValues.
     * - Recalculates deviation and updates the UI instantly.
     */
    // ------------------ REAL-TIME UPDATE ------------------
    handleKmChange(event) {
        const id = event.target.dataset.id;
        const value = Number(event.target.value);
        this.showFooter = true;

        this.data.forEach(log => {
            let isThisLogEdited = false; // Add a tracking variable

            log.visits.forEach(v => {
                if (v.visitId === id) {
                    v.adjustedKm = value;
                    isThisLogEdited = true; // Mark as found
                }
            });

            // ONLY recalculate and flag the log if it actually contains the edited visit
            if (isThisLogEdited) {
                log.isEdited = true; // FLAG THIS LOG FOR SAVING

                let { effectiveAdjustedKm, deviation } = this.calculateTotals(log.totalKm, log.dayOutKm, log.visits);

                log.totalAdjustedKm = effectiveAdjustedKm.toFixed(2);
                log.deviation = deviation.toFixed(2);
                log.showApproval = deviation > this.threshold;
                log.showSubmit = deviation <= this.threshold;
            }
        });

        this.evaluateApproval();
        this.evaluateMainButton();

        const existing = this.draftValues.find(d => d.Id === id);
        if (existing) {
            existing.Adjusted_KM__c = value;
        } else {
            this.draftValues.push({ Id: id, Adjusted_KM__c: value });
        }
        this.data = [...this.data];
    }

    /**
     * Checks global deviation states across loaded records:
     * - Flags the showApprovalButton if any record breaches threshold.
     * - Determines if routing should go to 'Submit' or 'Submit for Approval'.
     */
    evaluateApproval() {
        this.showApprovalButton = this.data.some(log => log.showApproval);
    }

    /**
     * Commits all pending draft edits to the database:
     * - Updates Visit records and corresponding Log deviation values.
     * - Clears draft state and gracefully reloads UI on success.
     */
    // ------------------ SAVE ------------------
    handleSaveAll() {
        const deviationUpdates = this.data
            //  take the logs that have visits and edited
            .filter(log => log.hasVisits && log.isEdited) 
            .map(log => {
                let { deviation } = this.calculateTotals(log.totalKm, log.dayOutKm, log.visits);

                return {
                    Id: log.id,
                    Total_Deviation_Percentage__c: Number(deviation.toFixed(2))
                };
            });

        Promise.all([
            updateAdjustedKM({ visits: this.draftValues }),
            updateDeviation({ logs: deviationUpdates })
        ])
        .then(() => {
            this.showToast('Success', 'Saved Successfully', 'success');
            this.draftValues = [];
            this.showFooter = false;
            this.loadData();
        })
        .catch(error => {
            // This will print the exact Salesforce error to your browser console (F12)
            console.error('Apex Save Error: ', JSON.parse(JSON.stringify(error))); 
            
            // This will try to show the exact error message in the red toast
            let errorMsg = error.body?.message || error.body?.pageErrors?.[0]?.message || 'Error saving data';
            this.showToast('Error', errorMsg, 'error');
        });
    }

    // /**
    //  * Processes standard submissions:
    //  * - Marks targeted Daily Logs as submitted.
    //  * - Updates UI state variables to reflect the change upon success.
    //  */
    // handleSubmit() {
    //     const logIds = this.data.map(log => log.id);
    //     submitLogs({ logIds })
    //     .then(() => {
    //         this.showToast('Success', 'Submitted Successfully', 'success');
    //         this.data.forEach(log => {
    //             log.submitStatus = true;
    //         });
    //         this.evaluateMainButton();
    //         this.data = [...this.data];
    //     })
    //     .catch(error => {
    //         this.showToast('Error', error.body?.message || 'Error', 'error');
    //     });
    // }

    /**
     * Processes submissions requiring Manager Approval:
     * - Triggers Apex to route logs via standard Approval Process.
     * - Updates UI state to display pending approval status on success.
     */
    handleSubmitForApproval() {
        const logIds = this.data.map(log => log.id);
        submitForApproval({ logIds })
        .then(() => {
            this.showToast('Success', 'Submitted for Approval', 'success');
            this.data.forEach(log => {
                log.approvalStatus = 'Submit for Approval';
            });
            this.evaluateMainButton();
            this.data = [...this.data];
        })
        .catch(error => {
            this.showToast('Error', error.body?.message || 'Error', 'error');
        });
    }

    /**
     * Discards all unsaved user edits:
     * - Clears the internal draft values array.
     * - Re-fetches clean data from the server to reset the UI.
     */
    handleCancelAll() {
        this.draftValues = [];
        this.showFooter = false;
        this.loadData();
    }

    /**
     * Centralized utility for triggering Toast notifications:
     * - Dispatches Lightning standard event for user feedback.
     * - Supports success, error, and warning variants.
     */
    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    /**
     * Calculates overall summary metrics for the UI footer:
     * - Aggregates Total System KM and Total Adjusted KM across all logs.
     * - Returns the overall calculated deviation percentage.
     */
    get summaryData() {
        let systemTotal = 0;
        let adjustedTotal = 0;

        this.data.forEach(log => {
            systemTotal += Number(log.totalKm || 0);
            adjustedTotal += Number(log.totalAdjustedKm || 0);
        });

        let deviation = systemTotal ? (Math.abs(adjustedTotal - systemTotal) / systemTotal) * 100 : 0;

        return {
            systemKm: systemTotal.toFixed(2),
            adjustedKm: adjustedTotal.toFixed(2),
            deviation: deviation.toFixed(2)
        };
    }
}