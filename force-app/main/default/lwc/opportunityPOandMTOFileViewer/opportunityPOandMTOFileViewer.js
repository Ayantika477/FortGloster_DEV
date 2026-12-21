import { LightningElement, api, track } from 'lwc';
import getOpportunityFiles from '@salesforce/apex/OpportunityPOandMTOFileViewerController.getOpportunityFiles';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class OpportunityPOandMTOFileViewer extends LightningElement {

    @api recordId;

  
    @track mtoFiles = [];
    @track isLoading = true;

    connectedCallback() {
        this.loadFiles();
    }

    async loadFiles() {

        try {

            this.isLoading = true;

            const result = await getOpportunityFiles({
                opportunityId: this.recordId
            });

         

            this.mtoFiles = (result?.mtoFiles || []).map(file => ({
                ...file,
                iconName: this.getIcon(file.fileType)
            }));

        } catch (error) {

            console.error(error);

            this.showToast(
                'Error',
                error.body?.message ||
                'Unable to load files',
                'error'
            );

        } finally {

            this.isLoading = false;
        }
    }

    getIcon(fileType) {

        if (!fileType) {
            return 'doctype:attachment';
        }

        const type = fileType.toLowerCase();

        if (type.includes('pdf')) {
            return 'doctype:pdf';
        }

        if (
            type.includes('xls') ||
            type.includes('xlsx') ||
            type.includes('excel')
        ) {
            return 'doctype:excel';
        }

        if (
            type.includes('doc') ||
            type.includes('docx') ||
            type.includes('word')
        ) {
            return 'doctype:word';
        }

        if (
            type.includes('png') ||
            type.includes('jpg') ||
            type.includes('jpeg') ||
            type.includes('gif')
        ) {
            return 'doctype:image';
        }

        if (
            type.includes('ppt') ||
            type.includes('pptx')
        ) {
            return 'doctype:ppt';
        }

        if (
            type.includes('zip') ||
            type.includes('rar')
        ) {
            return 'doctype:zip';
        }

        if (
            type.includes('csv') ||
            type.includes('txt')
        ) {
            return 'doctype:txt';
        }

        return 'doctype:attachment';
    }

    handlePreview(event) {

        const url = event.currentTarget.dataset.url;

        if (url) {
            window.open(url, '_blank');
        }
    }

    handleDownload(event) {

        const url = event.currentTarget.dataset.url;

        if (url) {
            window.open(url, '_blank');
        }
    }

    showToast(title, message, variant) {

        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant
            })
        );
    }


    get hasMtoFiles() {
        return this.mtoFiles && this.mtoFiles.length > 0;
    }

   get hasAnyFiles() {
    return this.hasMtoFiles;
}
}