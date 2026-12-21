/**
 * REST endpoint consumed by SAP B1.
 * SAP hits: GET /services/apexrest/opportunity/?opportunityId=<Id>
 * Only returns data when the Opportunity StageName = 'Closed Won'.
 */
@RestResource(urlMapping='/opportunity/*')
global with sharing class OpportunitySAPIntegrationService {

    @HttpGet
    global static void getOpportunityDetails() {
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        res.addHeader('Content-Type', 'application/json');

        String oppCode = req.params.get('oppId'); // e.g. OPP-0726-0035, maps to Opp_ID__c

        // --- Step 3: Validate input ---
        if (String.isBlank(oppCode)) {
            res.statusCode = 400;
            res.responseBody = Blob.valueOf(
                JSON.serialize(new ResponseWrapper(false, 'Missing required parameter: oppId', null))
            );
            return;
        }

        // --- Step 7: Handle query errors ---
        List<Opportunity> opps;
        try {
            opps = [
                SELECT Id, Name, Amount, StageName, CloseDate, Account.Id, Account.Name, Opp_ID__c
                FROM Opportunity
                WHERE Opp_ID__c = :oppCode
                LIMIT 1
            ];
        } catch (Exception e) {
            res.statusCode = 400;
            res.responseBody = Blob.valueOf(
                JSON.serialize(new ResponseWrapper(false, 'Error querying Opportunity: ' + e.getMessage(), null))
            );
            return;
        }

        if (opps.isEmpty()) {
            res.statusCode = 404;
            res.responseBody = Blob.valueOf(
                JSON.serialize(new ResponseWrapper(false, 'Opportunity not found for given Id', null))
            );
            return;
        }

        Opportunity opp = opps[0];

        // --- Step 4: Closed Won filter ---
        if (opp.StageName != 'Closed Won') {
            res.statusCode = 409; // Conflict - valid record, but not eligible
            res.responseBody = Blob.valueOf(
                JSON.serialize(new ResponseWrapper(false, 'Opportunity not eligible - StageName is not Closed Won', null))
            );
            return;
        }

        // --- Step 5: Query Opportunity Line Items ---
        List<OpportunityLineItem> lineItems = [
            SELECT Id, Product2.Name, Product2.ProductCode, Quantity, UnitPrice, TotalPrice
            FROM OpportunityLineItem
            WHERE OpportunityId = :opp.Id
        ];

        // --- Step 6: Build JSON response ---
        OpportunityDataWrapper data = new OpportunityDataWrapper();
        data.opportunityId   = opp.Id;
        data.oppCode         = opp.Opp_ID__c;
        data.opportunityName = opp.Name;
        data.amount          = opp.Amount;
        data.stage           = opp.StageName;
        data.closeDate       = opp.CloseDate;
        data.accountId       = opp.Account != null ? opp.Account.Id : null;
        data.accountName     = opp.Account != null ? opp.Account.Name : null;
        data.lineItems       = new List<LineItemWrapper>();

        for (OpportunityLineItem li : lineItems) {
            LineItemWrapper liw = new LineItemWrapper();
            liw.productName = li.Product2 != null ? li.Product2.Name : null;
            liw.quantity    = li.Quantity;
            liw.unitPrice   = li.UnitPrice;
            liw.totalPrice  = li.TotalPrice;
            data.lineItems.add(liw);
        }

        res.statusCode = 200;
        res.responseBody = Blob.valueOf(
            JSON.serialize(new ResponseWrapper(true, 'Success', data))
        );
    }

    // ---------- Wrapper classes (define the JSON shape) ----------

    global class ResponseWrapper {
        global Boolean success;
        global String message;
        global OpportunityDataWrapper data;

        global ResponseWrapper(Boolean success, String message, OpportunityDataWrapper data) {
            this.success = success;
            this.message = message;
            this.data = data;
        }
    }

    global class OpportunityDataWrapper {
        global String opportunityId;
        global String oppCode;
        global String opportunityName;
        global Decimal amount;
        global String stage;
        global Date closeDate;
        global String accountId;
        global String accountName;
        global List<LineItemWrapper> lineItems;
    }

    global class LineItemWrapper {
        global String productName;
        global Decimal quantity;
        global Decimal unitPrice;
        global Decimal totalPrice;
    }
}