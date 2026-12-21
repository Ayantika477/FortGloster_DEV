import { LightningElement, track, wire } from 'lwc';
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import VISIT_OBJECT from '@salesforce/schema/CheckIn_CMV__Visit__c';
import TYPE_FIELD from '@salesforce/schema/CheckIn_CMV__Visit__c.Type__c';
import STATUS_FIELD from '@salesforce/schema/CheckIn_CMV__Visit__c.Customer_Status__c';
import getDistanceFromLastVisit from '@salesforce/apex/GoogleRoadsController.getDistanceFromLastVisit';
import getAccounts from '@salesforce/apex/VisitCreateWithCheckInController.getAccounts';
import createVisit from '@salesforce/apex/VisitCreateWithCheckInController.createVisit';
import { NavigationMixin } from 'lightning/navigation';
import { RefreshEvent } from 'lightning/refresh';
import checkPreviousVisitOrTodayAttendance from '@salesforce/apex/VisitCreateWithCheckInController.checkPreviousVisitOrTodayAttendance';

export default class VisitCreateWithCheckIn extends NavigationMixin(LightningElement) {

    @track typeValue;
    @track statusValue;
    @track selectedAccount;
    @track remarks;
    @track typeOptions = [];
    @track statusOptions = [];
    @track showDropdown = false;
    @track accountOptions = [];
    isLoading = false;
    location;
    recordTypeId;
    @track todayDate;
    @track description;
    @track errors = {
        location: '',
        type: '',
        status: '',
        account: '',
        description: ''
    };
    @track showForm = true;
    @track validationMessage = '';
    @track blockedVisitId;
    @track searchKey = '';
    @track filteredAccounts = [];

    // Set current date on load
    connectedCallback() {
        const today = new Date();
        this.todayDate = today.toISOString().split('T')[0];

        this.checkInitialValidation();
    }
    
    // handleSearchChange(event) {
    //     this.searchKey = event.target.value;
    //     this.showDropdown = true; //show dropdown while typing

    //     if (this.searchKey) {
    //         this.filteredAccounts = this.accountOptions.filter(acc =>
    //             acc.label.toLowerCase().includes(this.searchKey.toLowerCase())
    //         );
    //     } else {
    //         this.filteredAccounts = [];
    //         this.selectedAccount = null;
    //     }
    // }

    handleSearchChange(event) {
       
        this.searchKey = event.detail.value; 
        this.showDropdown = true;

        // If the user clears the text (empty or just spaces)
        if (!this.searchKey || this.searchKey.trim() === '') {
            this.filteredAccounts = [...this.accountOptions];
            this.selectedAccount = null; // Clear the backend selection
        } else {
            // Filter the list based on what they typed
            const searchString = this.searchKey.trim().toLowerCase();
            this.filteredAccounts = this.accountOptions.filter(acc =>
                acc.label.toLowerCase().includes(searchString)
            );
        }
    }
// Show options when user clicks the input
    showOptions() {
    this.showDropdown = true;
    if (!this.searchKey || this.searchKey.trim() === '') {
        this.filteredAccounts = [...this.accountOptions];
    }
}

// Hide options when user clicks away
hideOptions() {
    this.showDropdown = false;
}

// Handle user clicking a record from the dropdown
handleSelectAccount(event) {
    
    this.selectedAccount = event.currentTarget.dataset.id;
    this.searchKey = event.currentTarget.dataset.name; 
    
   
    this.showDropdown = false;
    
   
    this.errors.account = '';
}

    async checkInitialValidation() {
        try {
            console.log('Checking previous visit for validation...');
            const validation = await checkPreviousVisitOrTodayAttendance();
            console.log('Validation result:', validation);

            // No attendance
            if (validation.noAttendance) {
                this.showForm = false;
                this.validationMessage = '⚠️ Please mark attendance first before creating a visit.';
                return;
            }

            // ❌ Day Out (PUT HERE)
            if (validation.isDayOutDone) {
                this.showForm = false;
                this.validationMessage =
                    '⚠️ Your Day Out is completed. You cannot create any more visits for today.';
                return;
            }

            //  Active visit exists
            if (!validation.allowCheckIn) {
                this.showForm = false;
                this.blockedVisitId = validation.visitId;

                this.validationMessage =
                    '⚠️ Your previous visit is not checked out. Please complete it first.';
                return;
            }

            // All good
            this.showForm = true;


        } catch (error) {
            this.showToast('Error', error?.body?.message || error, 'error');
        }
    }


    // Step 1: Get Object Info
    @wire(getObjectInfo, { objectApiName: VISIT_OBJECT })
    objectInfo({ data, error }) {
        if (data) {
            this.recordTypeId = data.defaultRecordTypeId;
        }
    }

    // Step 2: Get Type__c Picklist
    @wire(getPicklistValues, {
        recordTypeId: '$recordTypeId',
        fieldApiName: TYPE_FIELD
    })
    wiredType({ data, error }) {
        if (data) {
            this.typeOptions = data.values;
        }
    }

    // Step 3: Get Customer_Status__c Picklist
    @wire(getPicklistValues, {
        recordTypeId: '$recordTypeId',
        fieldApiName: STATUS_FIELD
    })
    wiredStatus({ data, error }) {
        if (data) {
            this.statusOptions = data.values;
        }
    }

    // ===== HANDLERS =====
    handleTypeChange(event) {
        this.typeValue = event.detail.value;
        this.resetFields();
    }

    handleStatusChange(event) {
        this.statusValue = event.detail.value;

        if (this.statusValue === 'Existing') {
            this.loadAccounts();
        }
    }

    handleAccountChange(event) {
        this.selectedAccount = event.detail.value;
    }

    handleRemarksChange(event) {
        this.remarks = event.detail.value;
    }

    // ===== UI CONDITIONS =====
    get showCustomerStatus() {
        return this.typeValue === 'Customer Visit' || this.typeValue === 'Dealer_Distributor';
    }

    get showAccountLookup() {
        return this.showCustomerStatus && this.statusValue === 'Existing';
    }

    get showHiMessage() {
        return this.showCustomerStatus && this.statusValue === 'New';
    }

    get showRemarks() {
        return this.typeValue === 'Other' || this.typeValue === 'Office Visit';
    }

    // ===== HELPERS =====
    resetFields() {
        this.statusValue = null;
        this.selectedAccount = null;
        this.accountOptions = [];
        this.filteredAccounts = []; 
         this.searchKey = '';
    }

    loadAccounts() {
        getAccounts({ typeValue: this.typeValue })
            .then(result => {
                this.accountOptions = result.map(acc => ({
                    label: acc.Name,
                    value: acc.Id
                }));

                this.filteredAccounts = [...this.accountOptions]; // populate filtered accounts

                if (this.accountOptions.length === 0) {
                    this.showToast('Info', 'No Customer found for selected Type = \'Existing\'. So please choose \'NEW\'', 'info');
                    // Show error msg
                    this.errors.account = 'No customer found. Please choose NEW.';
                }
            })
            .catch(error => {
                console.error(error);
            });
    }

    // async handleGetLocation() {
    //     this.isLoading = true;
    //     try {
    //         this.location = await this.getCurrentLocation();
    //         this.latitude = this.location.latitude;
    //         this.longitude = this.location.longitude;
    //         console.log('Loacation: ', this.location);
    //         this.showToast('Success', 'Location fetched successfully', 'info');
    //     } catch (error) {
    //         this.showToast('Error', error, 'error');
    //     } finally {
    //         this.isLoading = false;
    //     }
    // }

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

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({ title, message, variant })
        );
    }

    handleDescriptionChange(event) {
        this.description = event.detail.value;
    }

    get showDescription() {
        return this.typeValue === 'Other';
    }

    validateFields() {
        let isValid = true;

        // Reset errors
        this.errors = {
            // location: '',
            type: '',
            status: '',
            account: '',
            description: ''
        };

        // 1. Location mandatory
        // if (!this.latitude || !this.longitude) {
        //     this.errors.location = 'Please fetch location before Check-In';
        //     isValid = false;
        // }

        // 2. Type mandatory
        if (!this.typeValue) {
            this.errors.type = 'Please select Type';
            isValid = false;
        }

        // 3. Customer Status mandatory (if visible)
        if (this.showCustomerStatus && !this.statusValue) {
            this.errors.status = 'Please select Customer Status';
            isValid = false;
        }

        // 4. Account mandatory (if Existing)
        if (this.showAccountLookup && !this.selectedAccount) {
            this.errors.account = 'Please select Customer';
            isValid = false;
        }
        // 5. Description mandatory when Type = Other
        if (this.typeValue === 'Other' && !this.description) {
            this.errors.description = 'Please enter Description';
            isValid = false;
        }


        return isValid;
    }
    // async handleCheckIn() {
    //     const isValid = this.validateFields();
    //     if (!isValid) {
    //         return;
    //     }

    //     if (this.isLoading) return;
    //     this.isLoading = true;

    //     try {
    //         // Get current location
    //         let location = this.location;
    //         if (!this.location) {
    //             this.showToast('Error', 'Unable to get current location', 'error');
    //             return;
    //         } else {
    //             this.showToast('Success', 'Location fetched successfully', 'info');
    //             console.log('Location: ', location);
    //         }


    //     } catch (error) {
    //         this.showToast('Error', error?.body?.message || error, 'error');
    //     } finally {
    //         this.isLoading = false;
    //     }

    //     // future logic (save record)
    //     this.showToast('Success', 'Validation Passed ✅', 'success');
    // }
    async handleCheckIn() {
        const isValid = this.validateFields();
        if (!isValid) return;

        if (this.isLoading) return;
        this.isLoading = true;

        try {
            //  1. Check active visit
            const validation = await checkPreviousVisitOrTodayAttendance();
            // ❌ Day Out validation
            if (validation.isDayOutDone) {
                this.showToast(
                    'Error',
                    'Your Day Out is completed. You cannot create any more visits today.',
                    'error'
                );
                return;
            }

            if (!validation.allowCheckIn) {
                this.showToast('Error', 'Complete previous visit first', 'error');
                return;
            }

            //  2. Get location automatically
            let location;
            this.showToast('Info', 'Fetching location...', 'info');
            try {
                location = await this.getCurrentLocation();
                this.latitude = location.latitude;
                this.longitude = location.longitude;
            } catch (error) {
                this.showToast('Error', 'Unable to fetch location', 'error');
                return;
            }

            const now = new Date().toISOString();

            // 3. Get distance + duration
            let result = await getDistanceFromLastVisit({
                visitId: null,
                lat: this.latitude,
                lon: this.longitude
            });

            console.log('Distance Result:', result);

            let distanceKm = result?.distanceKm || '0 m';
            let duration = result?.durationText || '0 mins';
            let checkInAddress = result?.destinationAddress || null;

            // 4. Collect the attendance to link with visit
            const attendanceId = validation.attendanceId;

            //  5. Prepare payload
            const visitData = {
                type: this.typeValue ? this.typeValue : null,
                status: this.statusValue ? this.statusValue : null,
                accountId: this.selectedAccount ? this.selectedAccount : null,
                remarks: this.remarks ? this.remarks : null,
                latitude: this.latitude ? this.latitude : null,
                longitude: this.longitude ? this.longitude : null,
                distanceKm: distanceKm ? distanceKm : null,
                duration: duration ? duration : null,
                visitDateTime: now,
                description: this.description ? this.description : null,
                attendanceId: attendanceId ? attendanceId : null,
                checkInAddress: checkInAddress ? checkInAddress : null

            };

            //  6. Create Visit
            const visitId = await createVisit({ visitData });
            console.log('Visit Data to Create:', JSON.stringify(visitData));
            this.showToast(
                'Success',
                'Visit Created and Checked-In successfully .... ',
                'success'
            );

            // reload or refresh the page to reset the form and fetch the latest data
            window.location.reload();
            // this.dispatchEvent(new RefreshEvent());
            // this.navigateToVisit(visitId , 'Create');

        } catch (error) {
            this.showToast('Error', error?.body?.message || error, 'error');
        } finally {
            this.isLoading = false;
        }
    }
    resetForm() {
        this.typeValue = null;
        this.statusValue = null;
        this.selectedAccount = null;
        this.remarks = null;
        this.latitude = null;
        this.longitude = null;
    }

    navigateToVisit(recordId, msg) {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: msg && msg === 'Create' && recordId ? recordId : this.blockedVisitId,
                objectApiName: 'CheckIn_CMV__Visit__c',
                actionName: 'view'
            }
        });
    }
}