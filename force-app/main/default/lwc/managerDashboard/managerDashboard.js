import { LightningElement, wire, track } from 'lwc';
import getManagerOpportunities from '@salesforce/apex/ManagerDashboardController.getManagerOpportunities';
import reassign from '@salesforce/apex/ManagerReassignmentService.reassign';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class ManagerDashboard extends LightningElement {

    @track data = [];
    selectedUsers = {};

    @wire(getManagerOpportunities)
    wiredData({ data, error }) {
        if(data){

            this.data = data.map(row => {

                let userOptions = row.users.map(u => {
                    return { label: u.Name, value: u.Id };
                });

                return { 
                    ...row, 
                    userOptions,
                    oppLink: `/lightning/r/Opportunity/${row.oppId}/view`,
                    note: row.note ? row.note : 'No Note'
                };
            });

        }
    }

    handleUserChange(event){
    const oppId = event.target.name;
    const selectedUser = event.detail.value;

    console.log('Selected OppId:', oppId);
    console.log('Selected User:', selectedUser);

    this.selectedUsers[oppId] = selectedUser;
}

handleReassign(event){

    const oppId = event.target.name;
    const userId = this.selectedUsers[oppId];

    console.log('Reassign OppId:', oppId);
    console.log('UserId from map:', userId);

    if(!userId){
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Error',
                message: 'Please select a user before reassigning',
                variant: 'error'
            })
        );
        return;
    }

     reassign({ oppId: oppId, newUserId: userId })
    .then(() => {

        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Success',
                message: 'Reassigned successfully',
                variant: 'success'
            })
        );

    });
}
}