import { LightningElement, wire, track, api } from 'lwc';
import { CloseActionScreenEvent } from 'lightning/actions';
import getOppDetails from '@salesforce/apex/ProductConfigControllerMTO.getOppDetails';

import { loadStyle } from 'lightning/platformResourceLoader';
import MODAL_OVERRIDE from '@salesforce/resourceUrl/QuickActionModalOverride';

export default class BoqDocumentAndTechSpecificationsContainerMTO extends LightningElement {

    @api recordId; 
    @track oppName;
    @track pricebookId;
    @track showModal = true; 
    @track filters;
    @track description;

    
    connectedCallback() {
        Promise.all([
            loadStyle(this, MODAL_OVERRIDE)
        ]).catch(error => {
            console.error('Error loading custom modal styles', error);
        });
    }

    @wire(getOppDetails, { oppId: '$recordId' })
    wiredOpp({ data, error }) {
        if (data) {
            this.oppName = data.Name;
            this.pricebookId = data.Pricebook2Id;
        } else if (error) {
            console.error('Error fetching Opp details:', error);
        }
    }

    handleOpenModal(event) {
        this.filters = event.detail.filters;
        this.description = event.detail.description;
        this.showModal = true;
    }

    handleCloseModal() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    handleProductSelect(event) {
        const table = this.template.querySelector('c-quote-line-manager');

        if (table) {
            table.handleAddProduct({
                detail: {
                    description: event.detail.productName,
                    productId: event.detail.productId,
                    price: event.detail.price
                }
            });
        }
    }
}