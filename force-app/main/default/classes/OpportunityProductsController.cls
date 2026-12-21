public without sharing class OpportunityProductsController {

    public class LineItemWrapper {
        @AuraEnabled public Id id;
        @AuraEnabled public Id productId;
        @AuraEnabled public String opportunityName;
        @AuraEnabled public String quoteName;
        @AuraEnabled public String productName;
        @AuraEnabled public String productCode;
        @AuraEnabled public String description;
        @AuraEnabled public Decimal quantity;
        @AuraEnabled public Decimal salesPrice;
        @AuraEnabled public Decimal totalPrice;
        @AuraEnabled public Date serviceDate;
    }

    // ---------- Opportunity page ----------
    @AuraEnabled(cacheable=true)
    public static List<LineItemWrapper> getLineItems(Id opportunityId) {
        List<Opportunity> visibleOpp = [
            SELECT Id FROM Opportunity
            WHERE Id = :opportunityId
            WITH SYSTEM_MODE
            LIMIT 1
        ];
        if (visibleOpp.isEmpty()) {
            return new List<LineItemWrapper>();
        }
        return queryItems(opportunityId, null);
    }

 // ---------- Quote page ----------
@AuraEnabled(cacheable=true)
public static List<LineItemWrapper> getQuoteLineItems(Id quoteId) {
    List<LineItemWrapper> result = new List<LineItemWrapper>();

    List<Quote> quotes = [
        SELECT Id, Name
        FROM Quote
        WHERE Id = :quoteId
        WITH SYSTEM_MODE
        LIMIT 1
    ];
    if (quotes.isEmpty()) {
        return result;
    }

    for (QuoteLineItem qli : [
        SELECT Id, Product2Id, Product2.Name, Product2.ProductCode,
               Description, Quantity, UnitPrice, Subtotal, ServiceDate
        FROM QuoteLineItem
        WHERE QuoteId = :quoteId
        WITH SYSTEM_MODE
        ORDER BY CreatedDate ASC
        LIMIT 200
    ]) {
        LineItemWrapper w = new LineItemWrapper();
        w.id          = qli.Id;
        w.productId   = qli.Product2Id;
        w.quoteName   = quotes[0].Name;
        w.productName = qli.Product2.Name;
        w.productCode = qli.Product2.ProductCode;
        w.description = qli.Description;
        w.quantity    = qli.Quantity;
        w.salesPrice  = qli.UnitPrice;
        w.totalPrice  = qli.Subtotal;
        w.serviceDate = qli.ServiceDate;
        result.add(w);
    }
    return result;
}

    // ---------- Shared query ----------
    private static List<LineItemWrapper> queryItems(Id opportunityId, String quoteName) {
        List<LineItemWrapper> result = new List<LineItemWrapper>();

        for (OpportunityLineItem oli : [
            SELECT Id, Product2Id, Product2.Name, Product2.ProductCode,
                   Opportunity.Name, Description, Quantity, UnitPrice,
                   TotalPrice, ServiceDate
            FROM OpportunityLineItem
            WHERE OpportunityId = :opportunityId
            WITH SYSTEM_MODE
            ORDER BY CreatedDate ASC
            LIMIT 200
        ]) {
            LineItemWrapper w = new LineItemWrapper();
            w.id              = oli.Id;
            w.productId       = oli.Product2Id;
            w.opportunityName = oli.Opportunity.Name;
            w.quoteName       = quoteName;
            w.productName     = oli.Product2.Name;
            w.productCode     = oli.Product2.ProductCode;
            w.description     = oli.Description;
            w.quantity        = oli.Quantity;
            w.salesPrice      = oli.UnitPrice;
            w.totalPrice      = oli.TotalPrice;
            w.serviceDate     = oli.ServiceDate;
            result.add(w);
        }
        return result;
    }
}