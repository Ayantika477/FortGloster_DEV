import { LightningElement, track } from 'lwc';
import load500Data from '@salesforce/apex/lazyLoadingTabel.load500Data';
import loadMoreData from '@salesforce/apex/lazyLoadingTabel.loadMoreData';
import getTotalAccounts from '@salesforce/apex/lazyLoadingTabel.getTotalAccounts';

export default class LazyLoadingTabel extends LightningElement {
    data = [];
    totalRecords = 0;
    isLoading = false;
    hasMoreData = true;
    @track handleLoadMoreDataLength = 0;
    columns = [
        { label: 'Name', fieldName: 'Name' },
        { label: 'Industry', fieldName: 'Industry' },
        { label: 'Phone', fieldName: 'Phone' }
    ];
    
    connectedCallback() {
        this.loadInitialData();
        this.getTotalRecords();
    }

    loadInitialData() {
        this.isLoading = true;
        load500Data()
            .then(result => {
                this.data = result;
                this.hasMoreData = this.data.length < this.totalRecords;
                this.handleLoadMoreDataLength = this.data.length;
                this.isLoading = false;
            })
            .catch(error => {
                console.error('Error loading data:', error);
                this.isLoading = false;
            });
    }

    getTotalRecords() {
        getTotalAccounts()
            .then(result => {
                this.totalRecords = result;
            })
            .catch(error => {
                console.error('Error fetching total records:', error);
            });
    }

    handleLoadMore( event ) {

        try {
            const { target } = event;
            target.isLoading = true;
            const lastRecordId = this.data.length > 0 ? this.data[this.data.length - 1].Id : null;
            loadMoreData({ 
                lastName : this.data.length > 0 ? this.data[this.data.length - 1].Name : null,
                lastId : lastRecordId
             })
                .then(result => {
                    if (result.length > 0) {
                        this.data = [...this.data, ...result];
                        this.handleLoadMoreDataLength = this.data.length;
                    } else {
                        this.hasMoreData = false;
                    }
                    target.isLoading = false;
                })
                .catch(error => {
                    console.error('Error loading more data:', error);
                    target.isLoading = false;
                }); 
        }
        catch (error) {
            console.error('Error in handleLoadMore:', error);
        }
    }
}