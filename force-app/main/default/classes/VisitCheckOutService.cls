// Not use

public with sharing class VisitCheckOutService {

    /*@AuraEnabled
    public static String processCheckout(Id visitId, Decimal latitude, Decimal longitude) {

       
        // fetch visit record
        
        CheckIn_CMV__Visit__c visit = [
            SELECT
                CheckIn_CMV__Check_in_Date_Time__c,
                CheckIn_CMV__Check_in_Coordinates__Latitude__s,
                CheckIn_CMV__Check_in_Coordinates__Longitude__s,
                CheckIn_CMV__Check_out_Date_Time__c,
                CheckIn_CMV__Check_out_Coordinates__Latitude__s,
                CheckIn_CMV__Check_out_Coordinates__Longitude__s,
                CheckIn_CMV__Check_out_Distance__c
            FROM CheckIn_CMV__Visit__c
            WHERE Id = :visitId
            LIMIT 1
        ];

        // auto clean check out if check in missing
        Boolean checkInMissing =
            visit.CheckIn_CMV__Check_in_Date_Time__c == null ||
            visit.CheckIn_CMV__Check_in_Coordinates__Latitude__s == null ||
            visit.CheckIn_CMV__Check_in_Coordinates__Longitude__s == null;

        if (checkInMissing) {

            visit.CheckIn_CMV__Check_out_Date_Time__c = null;
            visit.CheckIn_CMV__Check_out_Coordinates__Latitude__s = null;
            visit.CheckIn_CMV__Check_out_Coordinates__Longitude__s = null;
            visit.CheckIn_CMV__Check_out_Distance__c = null;

            update visit;

            return 'NO_CHECKIN';
        }

      //calculate distance
        Decimal distance = calculateDistance(
            visit.CheckIn_CMV__Check_in_Coordinates__Latitude__s,
            visit.CheckIn_CMV__Check_in_Coordinates__Longitude__s,
            latitude,
            longitude
        );

        //update checkOut date
        visit.CheckIn_CMV__Check_out_Date_Time__c = System.now();
        visit.CheckIn_CMV__Check_out_Coordinates__Latitude__s = latitude;
        visit.CheckIn_CMV__Check_out_Coordinates__Longitude__s = longitude;
        visit.CheckIn_CMV__Check_out_Distance__c = distance;

        update visit;

        return 'SUCCESS';
    }

    
    //distance calculation
    
    private static Decimal calculateDistance(
        Decimal lat1,
        Decimal lon1,
        Decimal lat2,
        Decimal lon2
    ) {

        Double R = 6371.0; // Radius of Earth in KM

        Double dLat = (lat2 - lat1) * Math.PI / 180;
        Double dLon = (lon2 - lon1) * Math.PI / 180;

        Double a =
            Math.sin(dLat / 2) * Math.sin(dLat / 2) +
            Math.cos(lat1 * Math.PI / 180) *
            Math.cos(lat2 * Math.PI / 180) *
            Math.sin(dLon / 2) *
            Math.sin(dLon / 2);

        Double c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));

        Double result = R * c;

        return Decimal.valueOf(result).setScale(3);
    }*/
}