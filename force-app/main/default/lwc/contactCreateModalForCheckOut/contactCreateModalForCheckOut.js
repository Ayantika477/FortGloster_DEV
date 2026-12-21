import { LightningElement, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
export default class ContactCreateModalForCheckOut extends LightningElement {

    contactData = {};

    handleChange(event) {
        // this.contactData[event.target.name] = event.target.value;
        let value = event.target.value;

        if (event.target.name === 'phone') {
            value = value.replace(/\D/g, '');
            event.target.value = value;
        }


        this.contactData[event.target.name] = value;
    }

    // handleSave() {

    //     console.log('Saving contact data:', this.contactData);
    //     if (this.contactData.phone && this.contactData.phone.length !== 10) {
    //         const phoneInput = this.template.querySelector('lightning-input[name="phone"]');
    //         phoneInput.setCustomValidity('Enter a valid 10-digit phone number');
    //         // Toster or alert can be used here to show the error message to the user
    //         this.showToast('Error', 'Enter a valid 10-digit phone number', 'error');


    //         return;
    //     } else {
    //         this.dispatchEvent(new CustomEvent('save', {
    //             detail: this.contactData
    //         }));
    //     }
    // }
    handleSave() {

        console.log('Saving contact data:', this.contactData);

        let phone = (this.contactData.phone || '').replace(/\D/g, '');

        if (phone.length !== 10) {
            this.showToast('Error', 'Enter a valid 10-digit phone number', 'error');
            return;
        }

        // ✅ Save clean value
        this.contactData.phone = phone;
        if( !this.contactData){
            this.showToast('Error', 'Please fill in the required fields', 'error');
            return;
        }

        this.dispatchEvent(new CustomEvent('save', {
            detail: this.contactData
        }));
    }


    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({ title, message, variant })
        );
    }

    // handleSave() {
    //     const phoneInput = this.template.querySelector('lightning-input[name="phone"]');
    //     let phone = phoneInput.value;

    //     console.log('Raw phone from input:', phone);

    //     phone = (phone || '').replace(/\D/g, '').trim();

    //     console.log('Sanitized phone:', phone, 'Length:', phone.length);

    //     if (phone.length !== 10) {
    //         phoneInput.setCustomValidity('Enter a valid 10-digit phone number');
    //         phoneInput.reportValidity();
    //         console.error('Invalid phone number:', phone);
    //         return;
    //     }

    //     phoneInput.setCustomValidity('');
    //     phoneInput.reportValidity();

    //     // ✅ Ensure latest value is stored
    //     this.contactData.phone = phone;

    //     console.log('Saving contact data:', this.contactData);

    //     this.dispatchEvent(new CustomEvent('save', {
    //         detail: this.contactData
    //     }));
    // }

    handleClose() {
        this.dispatchEvent(new CustomEvent('close'));
    }
}