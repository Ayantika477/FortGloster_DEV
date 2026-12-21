import { LightningElement, api, wire, track } from 'lwc';
import { CloseActionScreenEvent } from 'lightning/actions';
import { getRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { RefreshEvent } from 'lightning/refresh';

import TYPE_FIELD from '@salesforce/schema/CheckIn_CMV__Visit__c.Type__c';
import CUSTOMER_STATUS from '@salesforce/schema/CheckIn_CMV__Visit__c.Customer_Status__c';
import ACCOUNT_FIELD from '@salesforce/schema/CheckIn_CMV__Visit__c.CheckIn_CMV__Account__c';

import getAccountContacts from '@salesforce/apex/VisitCheckoutController.getAccountContacts';
import createAccount from '@salesforce/apex/VisitCheckoutController.createAccount';
import createContact from '@salesforce/apex/VisitCheckoutController.createContact';
import checkoutVisit from '@salesforce/apex/VisitCheckoutController.checkoutVisit';
import getAccounts from '@salesforce/apex/VisitCheckoutController.getAccounts';

const FIELDS = [TYPE_FIELD, ACCOUNT_FIELD, CUSTOMER_STATUS];

export default class VisitCheckoutForm extends LightningElement {

    @api recordId;

    visitData;

    @track contactOptions = [];
    @track noContactFound = false;

    @track showContactModal = false;
    @track showAccountModal = false;
    @track accountSearchKey = '';
    @track filteredAccounts = [];
    @track showAccountDropdown = false;

    latitude;
    longitude;

    selectedAccountId;
    selectedContactId;

    contactData = {};
    accountData = {};

    isLoading = false;
    @track accountOptions = [];
    @track newCustomerStatus = false;
    recordTypeName;



    // =========================
    // GET VISIT DATA
    // =========================
    @wire(getRecord, { recordId: '$recordId', fields: FIELDS })
    wiredVisit({ error, data }) {
        if (data) {
            this.visitData = data;
            this.loadAccounts();
            const accId = data.fields.CheckIn_CMV__Account__c.value;
            console.log('Fetched Visit Data:', JSON.stringify(this.visitData));

            if (accId) {
                this.selectedAccountId = accId;
                this.loadContacts(accId);
            }

        } else if (error) {
            console.error(error);
        }
    }


    // =========================
    // LOAD ACCOUNTS
    // =========================

    loadAccounts() {

        //  ADD THIS CHECK
        if (!this.visitData) {
            console.log('visitData not ready');
            return;
        }

        const typeValue = this.visitData?.fields?.Type__c?.value;

        this.recordTypeName = (typeValue === 'Customer Visit') ? 'Customer' :
            (typeValue === 'Dealer' || typeValue === 'Dealer_Distributor') ? 'Dealer_Distributor' : null;

        console.log('Record Type Name:', this.recordTypeName);

        return getAccounts({ recordTypeName: this.recordTypeName })
            .then(result => {
                this.accountOptions = result.map(acc => ({
                    label: acc.Name,
                    value: acc.Id
                }));

                this.filteredAccounts = [...this.accountOptions]; // to search the accounts

                console.log('Loaded Accounts:', JSON.stringify(this.accountOptions));
            });
    }




    // custom search for account and show accounts

    handleAccountSearchChange(event) {
        this.accountSearchKey = event.detail.value;
        this.showAccountDropdown = true;

        if (!this.accountSearchKey || this.accountSearchKey.trim() === '') {
            this.filteredAccounts = [...this.accountOptions];
            this.selectedAccountId = null;
            this.contactOptions = []; // Clear contacts if account is cleared
        } else {
            const searchString = this.accountSearchKey.trim().toLowerCase();
            this.filteredAccounts = this.accountOptions.filter(acc =>
                acc.label.toLowerCase().includes(searchString)
            );
        }
    }

    showAccountOptions() {
        this.showAccountDropdown = true;
        if (!this.accountSearchKey || this.accountSearchKey.trim() === '') {
            this.filteredAccounts = [...this.accountOptions];
        }
    }

    hideAccountOptions() {

        setTimeout(() => {
            this.showAccountDropdown = false;
        }, 150);
    }

    handleSelectAccountItem(event) {
        this.selectedAccountId = event.currentTarget.dataset.id;
        this.accountSearchKey = event.currentTarget.dataset.name;
        this.showAccountDropdown = false;

        // Fetch the related contacts for this account!
        this.loadContacts(this.selectedAccountId);
    } //Account Search logic end here



    openAccountModal() {
        this.showAccountModal = true;
    }

    // =========================
    // GETTERS (TYPE LOGIC)
    // =========================
    get visitType() {
        return this.visitData?.fields?.Type__c?.value;
    }

    get isCustomerOrDealer() {
        return this.visitType === 'Customer Visit' || this.visitType === 'Dealer_Distributor';
    }

    get isOfficeVisitOROther() {
        return this.visitType === 'Office Visit' || this.visitType === 'Other';
    }

    get isCustomerStatusPresent() {
        const status = this.visitData?.fields?.Customer_Status__c?.value;
        return !!status;
    }

    get isNewCustomerStatus() {
        const status = this.visitData?.fields?.Customer_Status__c?.value;
        return status === 'New';
    }

    get contactOptionsLength() {
        return this.contactOptions.length > 0;
    }

    get accountOptionsLength() {
        // console.log('Account Options Length:', this.accountOptions.length);
        return this.accountOptions.length > 0;
    }

    get isOther() {
        return this.visitType === 'Other';
    }


    // =========================
    // CONTACT LOAD
    // =========================
    loadContacts(accountId) {
        console.log('Loading contacts for Account Id:', accountId);
        if (!accountId) return;

        getAccountContacts({ accountId })
            .then(result => {
                if (result.length === 0) {
                    this.noContactFound = true;
                    this.contactOptions = [];
                    console.log('No contacts found for this account.');
                } else {
                    this.noContactFound = false;
                    this.contactOptions = result.map(c => ({
                        label: c.Name,
                        value: c.Id
                    }));
                    console.log('Loaded Contacts:', JSON.stringify(this.contactOptions));
                }
            })
            .catch(error => console.error(error));
    }

    handleContactSelect(event) {
        this.selectedContactId = event.detail.value;
    }

    // handleAccountSelect(event) {
    //     this.selectedAccountId = event.detail.value;
    //     this.loadContacts(this.selectedAccountId);
    // }      -----> new method handleSelectAccountItem ( which is doing the same )

    // =========================
    // GEO LOCATION
    // =========================
    getCurrentLocation() {
        return new Promise((resolve, reject) => {
            navigator.geolocation.getCurrentPosition(
                position => {
                    this.latitude = Number(position.coords.latitude.toFixed(6));
                    this.longitude = Number(position.coords.longitude.toFixed(6));
                    resolve();
                },
                error => reject(error.message),
                { enableHighAccuracy: true }
            );
        });
    }

    // async handleGetLocation() {
    //     this.isLoading = true;

    //     try {
    //         await this.getCurrentLocation();
    //         this.showToast('Success', 'Location fetched successfully', 'info');
    //     } catch (error) {
    //         this.showToast('Error', error, 'error');
    //     } finally {
    //         this.isLoading = false;
    //     }
    // }

    // =========================
    // INPUT HANDLERS
    // =========================
    handleContactInputChange(event) {
        this.contactData[event.target.name] = event.target.value;
    }

    handleAccountInputChange(event) {
        this.accountData[event.target.name] = event.target.value;
    }

    // =========================
    // MODAL HANDLING
    // =========================
    // openAccountModal() {
    //     this.showAccountModal = true;
    // }

    closeAccountModal() {
        this.showAccountModal = false;
        this.accountData = {};
    }

    openContactModal() {

        console.log('Selected Account Id:', this.selectedAccountId);
        // console.log('Account Options Length:', this.accountOptionsLength);

        if (!this.accountOptionsLength) {
            this.showToast('Error', 'Please select or create an Account first', 'error');
            return;
        }
        this.showContactModal = true;
    }

    closeContactModal() {
        this.showContactModal = false;
        this.contactData = {};
    }

    // =========================
    // CREATE ACCOUNT
    // =========================
    // handleAccountCreated(event) {
    //     const accId = event.detail.accountId;

    //     // reload accounts
    //     this.loadAccounts();
    //     this.selectedAccountId = accId;

    //     console.log('------------ loadContacts called with Account -------------');

    //     this.loadContacts(accId);

    //     // call accountOptionsLength
    //     this.accountOptionsLength = this.accountOptions.length;

    //     console.log('Account options length:', this.accountOptionsLength);
    //     // console.log('Account List after Creation:', this.accountOptions);
    //     console.log('Newly Created Account Id:', accId);


    //     // close modal
    //     this.showAccountModal = false;
    // }

    // handleAccountCreated(event) {
    //     const accId = event.detail.accountId;

    //     this.loadAccounts();
    //     this.selectedAccountId = accId;

    //     console.log('------------ loadContacts called with Account -------------');

    //     this.loadContacts(accId);

    //     this.showAccountModal = false;
    // }

    handleAccountCreated(event) {
        const accId = event.detail.accountId;
        this.selectedAccountId = accId;
        this.showAccountModal = false;

        this.loadAccounts().then(() => {
            const found = this.accountOptions.find(acc => acc.value === accId);
            if (found) {
                this.accountSearchKey = found.label;
            }
            this.loadContacts(accId);
        });
    }
    // =========================
    // CREATE CONTACT
    // =========================

    saveContact(event) {
        // 👇 ADD THIS LINE
        this.contactData = event.detail;

        if (!this.contactData.contactName || !this.contactData.phone) {
            this.showToast('Error', 'Fill required fields', 'error');
            return;
        }

        createContact({
            contactData: this.contactData,
            accountId: this.selectedAccountId
        })
            .then(result => {
                this.selectedContactId = result.Id;

                this.contactOptions = [
                    ...this.contactOptions,
                    { label: this.contactData.contactName, value: result.Id }
                ];

                this.showToast('Success', 'Contact created', 'success');
                this.closeContactModal();
            })
            .catch(error => console.error(error));
    }

    // =========================
    // SAVE VISIT
    // =========================
    async handleSave() {

        // AUTO FETCH LOCATION
        try {
            this.isLoading = true;
            this.showToast('Info', 'Fetching location, please wait...', 'info');
            await this.getCurrentLocation();
        } catch (error) {
            this.showToast(
                'Error',
                'Location permission denied or unavailable',
                'error'
            );
            this.isLoading = false;
            return;
        }

        // Account mandatory when Customer Status = 'New'
        if (this.isNewCustomerStatus && !this.selectedAccountId) {
            this.showToast('Error', 'Account is mandatory for New Customers. Please select or create an Account.', 'error');
            this.isLoading = false;
            return;
        }

        // if (this.isOther && !this.selectedAccountId) {
        //     this.showToast('Error', 'Please select or create an Account', 'error');
        //     this.isLoading = false; // ✅ add this
        //     return;
        // }

        // FORM VALIDATION
        const fields = this.template.querySelectorAll('lightning-input-field');
        let isValid = true;

        fields.forEach(field => {
            if (!field.reportValidity()) {
                isValid = false;
            }
        });

        if (!isValid) {
            this.isLoading = false;
            return;
        }

        // COLLECT DATA
        const formData = {};

        fields.forEach(field => {
            formData[field.fieldName] = field.value;
        });

        formData.latitude = this.latitude;
        formData.longitude = this.longitude;
        formData.contactId = this.selectedContactId;
        formData.accountId = this.selectedAccountId;
        formData.recordId = this.recordId;

        // this.isLoading = true;

        try {
            await checkoutVisit({ visitData: formData });
            console.log('Checkout Payload:', JSON.stringify(formData));
            this.showToast('Success', 'Visit checked out successfully', 'success');

            this.dispatchEvent(new CloseActionScreenEvent());
            // this.dispatchEvent(new RefreshEvent());

            // I want after 

            window.location.reload();
            this.handleCancel();

        } catch (error) {
            this.showToast('Error', error?.body?.message || error, 'error');
        } finally {
            this.isLoading = false;
        }
    }

    // =========================
    // TOAST
    // =========================
    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    // =========================
    // HANDLE CANCEL
    // =========================
    // Close Modal
    handleCancel() {
        this.dispatchEvent(new CustomEvent('close'));
    }
}