import { LightningElement } from 'lwc';
// import markDayIn from '@salesforce/apex/DailyLogController.markDayIn';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class DailyDayIn extends LightningElement {

    // Not use this lwc yet.
    /*handleDayIn() {

        if (navigator.geolocation) {

            navigator.geolocation.getCurrentPosition(
                position => {

                    const latitude = position.coords.latitude;
                    const longitude = position.coords.longitude;

                    markDayIn({ latitude: latitude, longitude: longitude })
                        .then(result => {

                            this.dispatchEvent(
                                new ShowToastEvent({
                                    title: 'Success',
                                    message: 'Day In Successful',
                                    variant: 'success'
                                })
                            );

                        })
                        .catch(error => {
                            this.dispatchEvent(
                                new ShowToastEvent({
                                    title: 'Error',
                                    message: error.body.message,
                                    variant: 'error'
                                })
                            );
                        });

                },
                error => {
                    alert('Location access denied');
                }
            );

        } else {
            alert('Geolocation not supported');
        }
    }*/
}