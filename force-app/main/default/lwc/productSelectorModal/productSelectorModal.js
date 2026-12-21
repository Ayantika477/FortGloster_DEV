import { LightningElement, api, track } from 'lwc';
import getProducts from '@salesforce/apex/ProductConfigController.getProducts';

export default class ProductSelectorModal extends LightningElement {

    @api filters;

    @track products = [];
    selectedProductId;
    selectedPrice;

    // internal storage
    _pricebookId;
    _description;

  

    @api
    set pricebookId(value) {
        this._pricebookId = value;
        this.tryLoadProducts();
    }
    get pricebookId() {
        return this._pricebookId;
    }

    @api
    set description(value) {
        this._description = value;
        this.tryLoadProducts();
    }
    get description() {
        return this._description;
    }

   //load products

    tryLoadProducts() {
        console.log('pricebookId:', this._pricebookId);
        console.log('description:', this._description);

       
       if (this._description === undefined) {
    return;
}

        this.loadProducts();
    }

    loadProducts() {
        console.log('Calling Apex...');

        getProducts({
           searchKey: this._description || ''
            
        })
        .then(result => {
            console.log('Products:', result);
            this.products = result;
        })
        .catch(error => {
            console.error('Error:', error);
        });
    }

    //user action

    handleSelect(event) {
        this.selectedProductId = event.target.value;

        const selected = this.products.find(
            p => p.productId === this.selectedProductId
        );

        this.selectedPrice = selected?.unitPrice;
    }

    handleClose() {
        this.dispatchEvent(new CustomEvent('close'));
    }

    handleSave() {
        if (!this.selectedProductId) {
            alert('Please select a product');
            return;
        }

        const selectedProduct = this.products.find(
            p => p.productId === this.selectedProductId
        );

        this.dispatchEvent(new CustomEvent('productselect', {
            detail: {
                productId: selectedProduct.productId,
                price: selectedProduct.unitPrice,
                productName: selectedProduct.productName
            }
        }));
    }
}