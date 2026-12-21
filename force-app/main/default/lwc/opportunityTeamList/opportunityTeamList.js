import { LightningElement, api, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { refreshApex } from '@salesforce/apex';
import { registerRefreshHandler, unregisterRefreshHandler } from 'lightning/refresh';
import getTeamMembers from '@salesforce/apex/OpportunityTeamController.getTeamMembers';

const POPOVER_WIDTH = 400;
const POPOVER_HEIGHT = 200;
const GAP = 12;

export default class OpportunityTeamList extends NavigationMixin(LightningElement) {
    @api recordId; // Opportunity Id, auto-filled on the record page

    rows = [];
    totalCount = 0;

    showPopover = false;
    activeRow = {};
    popoverStyle = '';
    hideTimer;
    wiredResult;
    refreshHandlerId;

    @wire(getTeamMembers, { opportunityId: '$recordId' })
    wiredMembers(result) {
        this.wiredResult = result;
        const { data, error } = result;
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

    connectedCallback() {
        this.refreshHandlerId = registerRefreshHandler(this.template.host, () =>
            refreshApex(this.wiredResult)
        );
    }

    disconnectedCallback() {
        clearTimeout(this.hideTimer);
        unregisterRefreshHandler(this.refreshHandlerId);
    }

    // Adds a real URL to each row so "Open in new tab" opens the User record
    buildRows(records) {
        Promise.all(
            records.map((r) =>
                this[NavigationMixin.GenerateUrl]({
                    type: 'standard__recordPage',
                    attributes: {
                        recordId: r.userId,
                        objectApiName: 'User',
                        actionName: 'view'
                    }
                }).then((userUrl) => ({ ...r, userUrl }))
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

    // ---------- Hover popover (opens on the right) ----------
    handleLinkEnter(event) {
        clearTimeout(this.hideTimer);
        const id = event.currentTarget.dataset.id;
        const row = this.rows.find((r) => r.id === id);
        if (!row) {
            return;
        }
        const rect = event.currentTarget.getBoundingClientRect();

        let left = rect.right + GAP;
        let top = rect.top - 20;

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

    navigateToUser(userId) {
        this.showPopover = false;
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: userId,
                objectApiName: 'User',
                actionName: 'view'
            }
        });
    }

    handleUserClick(event) {
        if (this.isModifiedClick(event)) {
            return; // browser opens the real href in a new tab/window
        }
        event.preventDefault();
        const row = this.rows.find((r) => r.id === event.currentTarget.dataset.id);
        if (row) {
            this.navigateToUser(row.userId);
        }
    }

    handleHoverUserClick(event) {
        if (this.isModifiedClick(event)) {
            return;
        }
        event.preventDefault();
        this.navigateToUser(this.activeRow.userId);
    }
}