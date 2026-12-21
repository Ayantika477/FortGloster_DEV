import { LightningElement, api, track, wire } from 'lwc';

import { ShowToastEvent }
    from 'lightning/platformShowToastEvent';

import { CloseActionScreenEvent }
    from 'lightning/actions';

import getQuoteEmailDefaults
    from '@salesforce/apex/QuoteSPAEmailController.getQuoteEmailDefaults';

import sendQuoteEmail
    from '@salesforce/apex/QuoteSPAEmailController.sendQuoteEmail';

export default class QuoteEmailSenderAction
    extends LightningElement {

    @api recordId;

    @track isSending = false;

    @track errorMsg = '';
    @track successMsg = '';

    @track toAddress = '';
    @track ccAddress = '';

    @track emailSubject = '';
    @track emailBody = '';

    @track quoteNumber = '';

    // =====================================================
    // Load Defaults
    // =====================================================

    @wire(getQuoteEmailDefaults, { quoteId: '$recordId' })
    wiredDefaults({ data, error }) {

        if (data) {

            this.quoteNumber =
                data.quoteNumber || '';

            this.emailSubject =
                data.subject || '';

            this.emailBody =
                this.buildDefaultBody(data);
        }

        if (error) {

            console.error(
                'Error loading defaults',
                error
            );
        }
    }

    // =====================================================
    // Default Email Body
    // =====================================================

    buildDefaultBody(data) {

        return `Dear Sir/Madam,

Please find attached our Special Price Offer (${data.quoteNumber})
for ${data.oppName || ''}.

Account: ${data.accountName || ''}

Kindly review the attached PDF and revert with your feedback.

Regards,
Fort Gloster Industries Limited`;
    }

    // =====================================================
    // Dynamic Button Label
    // =====================================================

    get sendLabel() {

        return this.isSending
            ? 'Sending...'
            : 'Send Email';
    }

    // =====================================================
    // Input Handlers
    // =====================================================

    handleTo(event) {

        this.toAddress =
            event.target.value;
    }

    handleCc(event) {

        this.ccAddress =
            event.target.value;
    }

    handleSubject(event) {

        this.emailSubject =
            event.target.value;
    }

    handleBody(event) {

        this.emailBody =
            event.target.value;
    }

    // =====================================================
    // Close Action
    // =====================================================

    handleCancel() {

        this.dispatchEvent(
            new CloseActionScreenEvent()
        );
    }

    // =====================================================
    // Email Validation
    // =====================================================

    validateEmails(emailString) {

        if (!emailString) {

            return true;
        }

        const emails = emailString
            .split(',')
            .map(email => email.trim());

        const emailRegex =
            /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

        return emails.every(email =>
            emailRegex.test(email)
        );
    }

    // =====================================================
    // Form Validation
    // =====================================================

    validate() {

        // TO Required
        if (!this.toAddress ||
            !this.toAddress.trim()) {

            this.errorMsg =
                'Please enter at least one TO email address.';

            return false;
        }

        // TO Validation
        if (!this.validateEmails(
            this.toAddress
        )) {

            this.errorMsg =
                'Invalid TO email format. Use comma-separated emails.';

            return false;
        }

        // CC Validation
        if (this.ccAddress &&
            !this.validateEmails(
                this.ccAddress
            )) {

            this.errorMsg =
                'Invalid CC email format. Use comma-separated emails.';

            return false;
        }

        // Subject Validation
        if (!this.emailSubject ||
            !this.emailSubject.trim()) {

            this.errorMsg =
                'Subject cannot be empty.';

            return false;
        }

        return true;
    }

    // =====================================================
    // Send Email
    // =====================================================

    async sendEmail() {

        this.errorMsg = '';
        this.successMsg = '';

        if (!this.validate()) {

            return;
        }

        this.isSending = true;

        try {

            await sendQuoteEmail({

                quoteId:
                    this.recordId,

                toAddresses:
                    this.toAddress,

                ccAddresses:
                    this.ccAddress,

                subject:
                    this.emailSubject,

                body:
                    this.emailBody.replace(/\n/g, '<br/>')
            });

            this.successMsg =
                'Email sent successfully with PDF attached!';

            this.dispatchEvent(

                new ShowToastEvent({

                    title: 'Email Sent',

                    message:
                        `Quote ${this.quoteNumber} sent successfully.`,

                    variant: 'success'
                })
            );

            // Auto Close

            setTimeout(() => {

                this.dispatchEvent(
                    new CloseActionScreenEvent()
                );

            }, 1500);

        }
        catch (error) {

            this.errorMsg =
                error?.body?.message
                || 'Unknown error occurred.';

            this.dispatchEvent(

                new ShowToastEvent({

                    title: 'Send Failed',

                    message:
                        this.errorMsg,

                    variant: 'error',

                    mode: 'sticky'
                })
            );
        }
        finally {

            this.isSending = false;
        }
    }
}