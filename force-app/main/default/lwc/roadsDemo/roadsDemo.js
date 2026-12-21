// not use this lwc
import { LightningElement } from 'lwc';
// import snapToRoad from '@salesforce/apex/GoogleRoadsService.snapToRoad';

export default class RoadsMap extends LightningElement {

    /*snappedCoordinates = [];

    handleSnapToRoad() {
        
        // Example path (replace with dynamic lat/long)
        const pathList = [
            '22.932,88.418',
            '22.1232,88.718',
            '22.5726,88.3639',
            '22.932,88.418'
        ];

        snapToRoad({ pathList: pathList })
            .then(result => {
                let data = JSON.parse(result);
                this.processResponse(data);
            })
            .catch(error => {
                console.error(error);
            });
    }

    processResponse(data) {
        this.snappedCoordinates = [];

        data.snappedPoints.forEach(point => {
            this.snappedCoordinates.push({
                lat: point.location.latitude,
                lng: point.location.longitude
            });
        });

        console.log('Snapped Coordinates:', this.snappedCoordinates);
    }*/
}