import { LightningElement, track, api } from 'lwc';
import getUnitPrice from '@salesforce/apex/ProductConfigController.getUnitPrice';

export default class QuoteLineManager extends LightningElement {

    @track items = [];

@api
handleAddProduct(event) {

    const { description, productId, price } = event.detail;

    const newItem = {
        id: Date.now(),
        srNo: this.items.length + 1,
        description: description,
        productId: productId,
        qty: 1,
        price: price || 0,
        discount: 0,
        total: price || 0
    };

    this.items = [...this.items, newItem];
}

//calculation
handleChange(event) {
    const id = event.target.dataset.id;
    const field = event.target.dataset.field;
    const value = parseFloat(event.target.value) || 0;

    this.items = this.items.map(item => {
        if (item.id == id) {
            item[field] = value;

            let base = item.qty * item.price;
            item.total = base * (1 - item.discount / 100);
        }
        return item;
    });
}

    handleDelete(event) {
        const id = event.target.dataset.id;

        this.items = this.items
            .filter(item => item.id != id)
            .map((item, index) => ({
                ...item,
                srNo: index + 1
            }));
    }
}