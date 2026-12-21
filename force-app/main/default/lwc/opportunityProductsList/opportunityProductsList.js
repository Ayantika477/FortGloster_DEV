import { LightningElement, api, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import currencyCode from '@salesforce/i18n/currency';
import getLineItems from '@salesforce/apex/OpportunityProductsController.getLineItems';

const POPOVER_WIDTH = 400;
const POPOVER_HEIGHT = 200;
const GAP = 12;

export default class OpportunityProductsList extends NavigationMixin(LightningElement) {
    @api recordId;

    rows = [];
    totalCount = 0;
    currencyCode = currencyCode;
  

    showPopover = false;
    activeRow = {};
    popoverStyle = '';
    hideTimer;

 @wire(getLineItems, { opportunityId: '$recordId' })
wiredItems({ data, error }) {
    if (data) {
        this.totalCount = data.length;
        this.buildRows(data);
    } else if (error) {
        // eslint-disable-next-line no-console
        console.error(error);
        this.rows = [];
        this.totalCount = 0;
    }
}

    // Adds real URLs to each row so "Open in new tab" opens the correct record
    buildRows(records) {
        Promise.all(
            records.map((r) =>
                Promise.all([
                    this[NavigationMixin.GenerateUrl]({
                        type: 'standard__recordPage',
                        attributes: {
                            recordId: r.id,
                            objectApiName: 'OpportunityLineItem',
                            actionName: 'view'
                        }
                    }),
                    this[NavigationMixin.GenerateUrl]({
                        type: 'standard__recordPage',
                        attributes: {
                            recordId: r.productId,
                            objectApiName: 'Product2',
                            actionName: 'view'
                        }
                    })
                ]).then(([url, productUrl]) => ({ ...r, url, productUrl }))
            )
        )
            .then((result) => {
                this.rows = result;
            })
            .catch((e) => {
                // eslint-disable-next-line no-console
                console.error(e);
            });
    }

    get hasRecords() {
        return this.rows.length > 0;
    }

    disconnectedCallback() {
        clearTimeout(this.hideTimer);
    }

    // ---------- Hover popover (opens on the RIGHT side) ----------
    handleLinkEnter(event) {
        clearTimeout(this.hideTimer);
        const id = event.currentTarget.dataset.id;
        const row = this.rows.find((r) => r.id === id);
        if (!row) {
            return;
        }
        const rect = event.currentTarget.getBoundingClientRect();

        // Right side of the link
        let left = rect.right + GAP;
        let top = rect.top - 20;

        // If the screen edge is too close, keep the popover fully visible
        if (left + POPOVER_WIDTH > window.innerWidth - 8) {
            left = window.innerWidth - POPOVER_WIDTH - 8;
        }
        left = Math.max(8, left);
        top = Math.max(8, Math.min(top, window.innerHeight - POPOVER_HEIGHT - 8));

        this.popoverStyle = `top:${top}px;left:${left}px;width:${POPOVER_WIDTH}px;`;
        this.activeRow = row;
        this.showPopover = true;
    }

    handleLinkLeave() {
        this.scheduleHide();
    }

    handlePopoverEnter() {
        clearTimeout(this.hideTimer);
    }

    handlePopoverLeave() {
        this.scheduleHide();
    }

    scheduleHide() {
        clearTimeout(this.hideTimer);
        this.hideTimer = setTimeout(() => {
            this.showPopover = false;
        }, 200);
    }

    closePopover() {
        clearTimeout(this.hideTimer);
        this.showPopover = false;
    }

    // ---------- Navigation ----------
    isModifiedClick(event) {
        return event.ctrlKey || event.metaKey || event.shiftKey || event.button === 1;
    }

    handleProductClick(event) {
        if (this.isModifiedClick(event)) {
            return; // let the browser open the real href in a new tab/window
        }
        event.preventDefault();
        this.showPopover = false;
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: event.currentTarget.dataset.id,
                objectApiName: 'OpportunityLineItem',
                actionName: 'view'
            }
        });
    }

    handleHoverProductClick(event) {
        if (this.isModifiedClick(event)) {
            return;
        }
        event.preventDefault();
        this.showPopover = false;
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.activeRow.productId,
                objectApiName: 'Product2',
                actionName: 'view'
            }
        });
    }

}