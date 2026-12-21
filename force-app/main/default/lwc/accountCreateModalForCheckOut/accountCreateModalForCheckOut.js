import { LightningElement, api } from 'lwc';
import submitForApproval from '@salesforce/apex/VisitCheckoutController.submitForApproval';
import getAccountRecordTypeId from '@salesforce/apex/VisitCheckoutController.getAccountRecordTypeId';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import checkAccount from '@salesforce/apex/VisitCheckoutController.checkAccount';

export default class AccountCreateModalForCheckOut extends LightningElement {

    // @api recordTypeId;
    @api recordTypeName;
    isCustomerVisit = false;
    isDealerVisit = false;
    isLoading = true;
    showConfirmModal = false;
    pendingFields; // store form data

    connectedCallback() {
        //Loading state can be set to true if you want to show spinner until the logic is executed
        // this.isLoading = true;
        console.log('loading state on init:', this.isLoading);
        console.log('Received value:', this.recordTypeName);

        // DIRECT CHECK (NO TRANSFORMATION)
        this.isCustomerVisit = this.recordTypeName === 'Customer';
        this.isDealerVisit = (this.recordTypeName === 'Dealer_Distributor' || this.recordTypeName === 'Dealer');

    }

    handleFormLoad() {

        this.isLoading = false; // stop spinner when form ready
        console.log('loading state on form load:', this.isLoading);
    }

    handleSuccess(event) {
        const accountId = event.detail.id;

        submitForApproval({ recordId: accountId })
            .then(() => {
                this.dispatchEvent(new CustomEvent('accountcreated', {
                    detail: { accountId }
                }));
                this.isLoading = false;
                this.showToast('Success', 'Account created and submitted for approval', 'success');
            })
            .catch(error => {
                console.error('RT Error:', JSON.stringify(error));

                this.showToast('Error', error?.body?.message || 'RecordType fetch failed', 'error');
                this.isLoading = false;
            });
    }

    handleClose() {
        this.dispatchEvent(new CustomEvent('close'));
    }

    handlePhoneChange(event) {
        this.mobilePhone = event.target.value;
    }

    handleSubmit(event) {
        event.preventDefault();
        this.isLoading = true;

        const fields = event.detail.fields;
        const accountName = fields.Name;
        fields.MobilePhone = this.mobilePhone;

        // const fields = event.detail.fields;

        // ✅ PHONE VALIDATION (ONLY ADD THIS BLOCK)
        const phone = fields.Phone;

        const phoneRegex = /^[0-9]{10}$/;

        if (!phone || !phoneRegex.test(phone)) {
            this.showToast('Error', 'Please enter a valid 10-digit phone number', 'error');
            this.isLoading = false;
            return;
        }

        // Check mobile number before submit & 10 digits validation
        // if(!fields.MobilePhone || fields.MobilePhone.length !== 10) {
        // if (!this.mobilePhone || this.mobilePhone.length !== 10) {
        //     console.error('Invalid mobile number:', fields.MobilePhone, 'Length:', fields.MobilePhone ? fields.MobilePhone.length : 'N/A');
        //     this.showToast('Error', 'Please enter a valid 10-digit mobile number', 'error');
        //     this.isLoading = false;
        //     return;
        // }

        // console.log('Submitting form with fields:', JSON.stringify(fields));

        checkAccount({ accountName })
            .then(result => {

                // Exact match
                if (result.isFullyMatched) {
                    this.showToast('Error', result.message, 'error');
                    this.isLoading = false;
                    return;
                }

                // ⚠ Partial match → open modal
                if (result.isFuzzyMatched) {
                    this.showToast('Info', result.message, 'info');

                    this.showConfirmModal = true;
                    this.pendingFields = fields;

                    this.isLoading = false;
                    return;
                }

                //  No match → submit directly
                this.submitForm(fields);

            })
            .catch(error => {
                console.error(error);
                this.isLoading = false;
            });
    }
    submitForm(fields) {

        let devName;

        if (this.isDealerVisit) {
            fields.Dealer_DB_Status__c = 'New';
            fields.Active__c = false;
            devName = 'Dealer_Distributor';

        } else if (this.isCustomerVisit) {
            fields.Customer_Status__c = 'New';
            fields.Active__c = false;
            devName = 'Customer';
        }

        if (!devName) return;

        this.isLoading = true;

        getAccountRecordTypeId({ developerName: devName })
            .then(rtId => {
                fields.RecordTypeId = rtId;

                this.template
                    .querySelector('lightning-record-edit-form')
                    .submit(fields);

                this.isLoading = false;
            })
            .catch(error => {
                console.error(error);
                this.isLoading = false;
            });
    }

    handleConfirmYes() {
        this.showConfirmModal = false;

        this.submitForm(this.pendingFields);
    }

    handleConfirmNo() {
        this.showConfirmModal = false;
        this.pendingFields = null;
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

}