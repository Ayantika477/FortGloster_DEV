import { LightningElement, track } from 'lwc';
import getUserVisitData from '@salesforce/apex/VisitReportController.getUserVisitData';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class visitReport extends LightningElement {

    @track data = [];
    @track rawData = [];
    @track fromDate;
    @track toDate;
    @track isLoading = false;

    connectedCallback() {
        const today = new Date();
        const last7 = new Date();
        last7.setDate(today.getDate() - 7);

        this.toDate = this.formatDateForInput(today);
        this.fromDate = this.formatDateForInput(last7);

        this.loadDefaultData();
    }

    formatDateForInput(date) {
        return date.toISOString().split('T')[0];
    }

    // ===============================
    // 🔹 LOAD DEFAULT DATA
    // ===============================
    loadDefaultData() {
        this.isLoading = true;

        getUserVisitData({ fromDate: null, toDate: null })
            .then(result => {

                this.rawData = result;

                this.data = result.map(row => ({
                    ...row,
                    checkIn: this.formatDateTime(row.checkIn),
                    checkOut: this.formatDateTime(row.checkOut)
                }));

                this.data.sort((a, b) => {
                    if (a.fullName === b.fullName) {
                        return (a.dailyLogName || '').localeCompare(b.dailyLogName || '');
                    }
                    return (a.fullName || '').localeCompare(b.fullName || '');
                });

                this.data = this.formatGroupedData(this.data);
            })
            .catch(error => {
                console.error(error);
                this.showToast('Error', 'Failed to load data', 'error');
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    // ===============================
    // 🔹 DATE HANDLERS
    // ===============================
    handleFromDate(event) {
        this.fromDate = event.target.value;
    }

    handleToDate(event) {
        this.toDate = event.target.value;
    }

    // ===============================
    // 🔹 LOAD DATA WITH VALIDATION
    // ===============================
    handleLoad() {

        if (!this.fromDate || !this.toDate) {
            this.showToast('Error', 'Please select both From Date and To Date', 'error');
            return;
        }

        let from = new Date(this.fromDate);
        let to = new Date(this.toDate);

        if (from > to) {
            this.showToast('Error', 'From Date cannot be greater than To Date', 'error');
            return;
        }

        let diffDays = (to - from) / (1000 * 60 * 60 * 24);

        if (diffDays > 31) {
            this.showToast('Warning', 'Max 31 days allowed', 'warning');
            return;
        }

        this.isLoading = true;

        getUserVisitData({
            fromDate: this.fromDate,
            toDate: this.toDate
        })
            .then(result => {

                this.rawData = result;

                if (!result || result.length === 0) {
                    this.data = [];
                    this.showToast('Info', 'No data found', 'info');
                    return;
                }

                this.data = result.map(row => ({
                    ...row,
                    checkIn: this.formatDateTime(row.checkIn),
                    checkOut: this.formatDateTime(row.checkOut)
                }));

                this.data.sort((a, b) => {
                    if (a.fullName === b.fullName) {
                        return (a.dailyLogName || '').localeCompare(b.dailyLogName || '');
                    }
                    return (a.fullName || '').localeCompare(b.fullName || '');
                });

                this.data = this.formatGroupedData(this.data);
            })
            .catch(error => {
                console.error(error);
                this.showToast('Error', 'Failed to load data', 'error');
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    get isNoData() {
        return !this.data || this.data.length === 0;
    }

    handleRefresh() {
        this.showToast('Success', 'Data refreshed', 'success');
        window.location.reload();
    }

    // ===============================
    // 🔥 EXPORT FIXED
    // ===============================
    // handleExport() {

    //     // loadin start
    //     this.isLoading = true;
    //     this.showToast('Info', 'Preparing data for export...', 'info');

    //     if (!this.fromDate || !this.toDate) {
    //         this.showToast('Error', 'Select date range', 'error');
    //         return;
    //     }

    //     let from = new Date(this.fromDate);
    //     let to = new Date(this.toDate);

    //     if (from > to) {
    //         this.showToast('Error', 'Invalid date range', 'error');
    //         return;
    //     }

    //     let diffDays = (to - from) / (1000 * 60 * 60 * 24);

    //     if (diffDays > 7) {
    //         this.showToast('Warning', 'Max 7 days allowed for export', 'warning');
    //         return;
    //     }

    //     if (!this.rawData || this.rawData.length === 0) {
    //         this.showToast('Info', 'No data to export', 'info');
    //         return;
    //     }

    //     try {

    //         console.log('Exporting Data:', this.rawData);
    //         let csv = this.buildExcel(this.rawData);
    //         this.showToast('Info', 'Data generated creating csv file', 'info');
    //         console.log('Generated CSV:', csv);
    //         this.showToast('Info', 'Preparing download...', 'info');
    //         this.downloadCSV(csv);
    //         console.log('CSV download initiated');
    //         this.showToast('Success', 'Excel downloaded', 'success');

    //         this.isLoading = false;
    //     } catch (e) {
    //         console.error(e);
    //         this.showToast('Error', 'Export failed', 'error');
    //         this.isLoading = false;
    //     }
    // }

    handleExport() {

    // loading start
    this.isLoading = true;
    this.showToast('Info', 'Preparing data for export...', 'info');

    if (!this.fromDate || !this.toDate) {
        this.showToast('Error', 'Select date range', 'error');
        this.isLoading = false; // ✅ FIX
        return;
    }

    let from = new Date(this.fromDate);
    let to = new Date(this.toDate);

    if (from > to) {
        this.showToast('Error', 'Invalid date range', 'error');
        this.isLoading = false; // ✅ FIX
        return;
    }

    let diffDays = (to - from) / (1000 * 60 * 60 * 24);

    if (diffDays > 7) {
        this.showToast('Warning', 'Max 7 days allowed for export', 'warning');
        this.isLoading = false; // ✅ FIX
        return;
    }

    if (!this.rawData || this.rawData.length === 0) {
        this.showToast('Info', 'No data to export', 'info');
        this.isLoading = false; // ✅ FIX
        return;
    }

    try {

        console.log('Exporting Data:', this.rawData);
        let csv = this.buildExcel(this.rawData);

        this.showToast('Info', 'Data generated creating csv file', 'info');
        console.log('Generated CSV:', csv);

        this.showToast('Info', 'Preparing download...', 'info');
        this.downloadCSV(csv);

        console.log('CSV download initiated');
        this.showToast('Success', 'Excel downloaded', 'success');

    } catch (e) {
        console.error(e);
        this.showToast('Error', 'Export failed', 'error');
    } finally {
        this.isLoading = false; // ✅ GUARANTEED STOP
    }
}
    // ===============================
    // 🔹 BUILD CSV
    // ===============================
    buildExcel(data) {

        const headers = [
            'Full Name', 'Daily Log', 'BP Name', 'Account Type', 'Subject',
            'Contact Person', 'Profile Name', 'Bill To State', 'User State', 'Region',
            'Visit Number', 'Visit Type', 'Customer Status', 'Purpose',
            'Check In', 'Check Out', 'Check In Address', 'Check Out Address', 'Total KM'
        ];

        let rows = [];
        rows.push(headers.join(','));

        data.forEach(row => {

            let cleanRow = [
                row.fullName || '',
                row.dailyLogName || '',
                row.bpName || '',
                row.accType || '',
                row.subject || '',
                row.contactPerson || '',
                row.profileName || '',
                row.billToState || '',
                row.userState || '',
                row.region || '',
                row.visitNumber || '',
                row.visitType || '',
                row.customerStatus || '',
                row.purpose || '',
                row.checkIn ? this.formatDateTime(row.checkIn) : '',
                row.checkOut ? this.formatDateTime(row.checkOut) : '',
                row.checkInAddress || '',
                row.checkOutAddress || '',
                row.totalKM || ''
            ];

            rows.push(
                cleanRow.map(val => {
                    let v = val ? String(val).replace(/"/g, '""') : '';
                    return `"${v}"`;
                }).join(',')
            );
        });

        return rows.join('\n');
    }

    // ===============================
    // 🔹 DOWNLOAD CSV
    // ===============================
    // ===============================
// 🔹 DOWNLOAD CSV — LWS Safe
// ===============================
downloadCSV(csv) {
    // LWS blocks URL.createObjectURL() — use base64 data URI instead
    const base64 = 'data:text/csv;charset=utf-8;base64,' + btoa(unescape(encodeURIComponent(csv)));

    const link = document.createElement('a');
    link.setAttribute('href', base64);
    link.setAttribute('download', 'Visit_Report.csv');

    document.body.appendChild(link);
    link.click();
    document.body.removeChild(link);
}
    // downloadCSV(csv) {
    //     const blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' });

    //     const link = document.createElement('a');
    //     link.href = URL.createObjectURL(blob);

    //     // ✅ IMPORTANT FIX
    //     link.download = 'Visit_Report.csv';

    //     document.body.appendChild(link);
    //     link.click();
    //     document.body.removeChild(link);
    // }

    // ===============================
    // 🔹 GROUPING (UNCHANGED)
    // ===============================
    formatGroupedData(data) {
        let result = [];

        let currentUser = null;
        let currentLog = null;

        let logTotal = 0;
        let tempLogRows = [];

        const pushLogGroup = () => {
            if (tempLogRows.length > 0) {
                result.push({
                    isLogHeader: true,
                    dailyLogName: tempLogRows[0].dailyLogName,
                    dailyLogUrl: tempLogRows[0].dailyLogUrl,
                    logTotalKM: logTotal
                });

                result.push(...tempLogRows);
            }

            tempLogRows = [];
            logTotal = 0;
        };

        data.forEach((row, index) => {

            if (currentUser !== row.fullName) {
                pushLogGroup();

                result.push({
                    isUserHeader: true,
                    fullName: row.fullName
                });

                currentUser = row.fullName;
                currentLog = null;
            }

            if (currentLog !== row.dailyLogName) {
                pushLogGroup();
                currentLog = row.dailyLogName;
            }

            let km = parseFloat((row.totalKM || '0').replace('km', '').trim()) || 0;
            logTotal += km;

            tempLogRows.push({
                ...row,
                isData: true
            });

            if (index === data.length - 1) {
                pushLogGroup();
            }
        });

        return result;
    }

    // ===============================
    // 🔹 DATE FORMAT
    // ===============================
    formatDateTime(dateStr) {
        if (!dateStr) return '';

        const date = new Date(dateStr);

        return new Intl.DateTimeFormat('en-IN', {
            day: '2-digit',
            month: 'short',
            year: 'numeric',
            hour: '2-digit',
            minute: '2-digit',
            hour12: true
        }).format(date);
    }

    // ===============================
    // 🔹 TOAST
    // ===============================
    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant
            })
        );
    }
}