// public class QuoteSPAPDFController {
    
//     public Quote quoteRecord         { get; set; }
//     public List<SectionGroup> groups { get; set; }
//     public Decimal grandTotal        { get; set; }
    
//     public class SectionGroup {
//         public Integer               sectionNum    { get; set; }
//         public String                sectionHeader { get; set; }
//         public Decimal               subTotal      { get; set; }
//         public List<LineItemWrapper> lines         { get; set; }
        
//         public SectionGroup(Integer num, String header) {
//             this.sectionNum    = num;
//             this.sectionHeader = header;
//             this.subTotal      = 0;
//             this.lines         = new List<LineItemWrapper>();
//         }
//     }
    
//     public class LineItemWrapper {
//         public String  serialNo       { get; set; }
//         public String  description    { get; set; }
//         public Decimal qty            { get; set; }
//         public String  uom            { get; set; }
//         public String  color          { get; set; }
//         public Decimal lpPerMtr       { get; set; }
//         public Decimal discPercent    { get; set; }
//         public Decimal unitRatePerMtr { get; set; }
//         public Decimal totalAmount    { get; set; }
//     }
    
//     public QuoteSPAPDFController() {
//         String quoteId = ApexPages.currentPage().getParameters().get('id');
//         if (String.isBlank(quoteId)) return;
        
//         // ── 1. Query Quote ──────────────────────────────────────────
//         quoteRecord = [
//             SELECT  Id, Name, QuoteNumber, ExpirationDate,
//                     OpportunityId,
//                     Offer_Number__c,
//                     Validity_Date__c,
//                     Freight_Term__c,
//                     Site_Location__c,
//                     Payment_Term__c,
//                     GrandTotal,
//                     Account.Name,
//             	    Status,
//                     Account.BillingStreet,
//                     Account.BillingCity,
//                     Account.BillingState,
//                     Account.BillingPostalCode,
//                     Opportunity.Name,
//                     CreatedBy.Name,
//                     CreatedBy.Title,
//                     CreatedBy.MobilePhone,
//                     CreatedBy.Email
//             FROM Quote
//             WHERE Id = :quoteId
//             LIMIT 1
//         ];
        
//         // ── 2. Query QuoteLineItem ──────────────────────────────────
//         List<QuoteLineItem> oliList = [
//             SELECT  Id,
//                     Product2.Name,
//                     Product2.Description,
//                     Conductor__c,
//                     Core__c,
//                     Product_Description__c,
//                     Section_Header_Text__c,
//                     Color__c,
//                     UOM__c,
//                     Quantity,
//                     ListPrice__c,
//                     Product_Discount__c,
//                     UnitPrice,
//                     TotalPrice,
//                     SortOrder,
//                     Description
//             FROM QuoteLineItem
//             WHERE QuoteId = :quoteId
//             ORDER BY SortOrder ASC NULLS LAST
//         ];

//         // ── 3. Group by Product_Description__c ─────────────────────
//         Map<String, SectionGroup> sectionMap   = new Map<String, SectionGroup>();
//         List<String>              sectionOrder = new List<String>();
//         Integer                   secCounter   = 1;
//         grandTotal = 0;
        
//         for (QuoteLineItem oli : oliList) {
            
//             String sectionKey = String.isNotBlank(oli.Product_Description__c)
//                 ? oli.Product_Description__c
//                 : (String.isNotBlank(oli.Description)
//                 ? oli.Description
//                 : 'General');
            
//             if (!sectionMap.containsKey(sectionKey)) {
//                 SectionGroup grp = new SectionGroup(secCounter, sectionKey);
//                 sectionMap.put(sectionKey, grp);
//                 sectionOrder.add(sectionKey);
//                 secCounter++;
//             }
            
//             SectionGroup grp    = sectionMap.get(sectionKey);
//             Integer      secNum = grp.sectionNum;
//             Integer      lineNo = grp.lines.size() + 1;
            
//             // Serial number: 1.01, 1.02, 2.01 ...
//             String serial = secNum + '.' + (lineNo < 10 ? '0' : '') + lineNo;
            
//             // Description = {Core__c} X {Conductor__c} SQMM
//             String coreVal      = String.isNotBlank(oli.Core__c)      ? oli.Core__c.trim()      : '';
//             String conductorVal = String.isNotBlank(oli.Conductor__c) ? oli.Conductor__c.trim() : '';
//             String descriptionText = '';
            
//             if (String.isNotBlank(coreVal) && String.isNotBlank(conductorVal)) {
//                 descriptionText = coreVal + ' X ' + conductorVal + ' SQMM';
//             } else if (String.isNotBlank(coreVal)) {
//                 descriptionText = coreVal;
//             } else {
//                 descriptionText = oli.Product2.Name;
//             }
            
//             LineItemWrapper w    = new LineItemWrapper();
//             w.serialNo           = serial;
//             w.description        = descriptionText;
//             w.qty                = oli.Quantity            != null ? oli.Quantity            : 0;
//             w.uom                = 'Mtr';
//             w.color              = String.isNotBlank(oli.Color__c)  ? oli.Color__c : 'Black';
//             w.lpPerMtr           = oli.ListPrice__c        != null ? oli.ListPrice__c        : 0;
//             w.discPercent        = oli.Product_Discount__c != null ? oli.Product_Discount__c : 0;
//             w.unitRatePerMtr     = oli.UnitPrice           != null ? oli.UnitPrice           : 0;
//             w.totalAmount        = oli.TotalPrice          != null ? oli.TotalPrice          : 0;
            
//             grp.lines.add(w);
//             grp.subTotal += w.totalAmount;
//             grandTotal   += w.totalAmount;
//         }
        
//         // ── 4. Build ordered list ───────────────────────────────────
//         groups = new List<SectionGroup>();
//         for (String key : sectionOrder) {
//             groups.add(sectionMap.get(key));
//         }
//     }
// }
public class QuoteSPAPDFController {
    
    public Quote quoteRecord         { get; set; }
    public List<SectionGroup> groups { get; set; }
    public Decimal grandTotal        { get; set; }
    
    public class SectionGroup {
        public Integer               sectionNum    { get; set; }
        public String                sectionHeader { get; set; }
        public Decimal               subTotal      { get; set; }
        public List<LineItemWrapper> lines         { get; set; }
        
        public SectionGroup(Integer num, String header) {
            this.sectionNum    = num;
            this.sectionHeader = header;
            this.subTotal      = 0;
            this.lines         = new List<LineItemWrapper>();
        }
    }
    
    public class LineItemWrapper {
        public String  serialNo       { get; set; }
        public String  description    { get; set; }
        public Decimal qty            { get; set; }
        public String  uom            { get; set; }
        public String  color          { get; set; }
        public Decimal lpPerMtr       { get; set; }
        public Decimal discPercent    { get; set; }
        public Decimal unitRatePerMtr { get; set; }
        public Decimal totalAmount    { get; set; }
    }
    
    public QuoteSPAPDFController() {
        String quoteId = ApexPages.currentPage().getParameters().get('id');
        if (String.isBlank(quoteId)) return;
        
        // ── 1. Query Quote (with Opportunity T&C fields + Owner) ────
        quoteRecord = [
            SELECT  Id, Name, QuoteNumber, ExpirationDate,
                    OpportunityId,
                    Offer_Number__c,
                    GrandTotal,
                    Status,
                    ContactId,
                    Contact.Name,
                    Phone,
                    Email,
                    Account.Name,
                    Account.BillingStreet,
                    Account.BillingCity,
                    Account.BillingState,
                    Account.BillingPostalCode,
                    Opportunity.Name,
                    Opportunity.Owner.Name,
                    Opportunity.Owner.Title,
                    Opportunity.Owner.MobilePhone,
                    Opportunity.Owner.Email,
                    Opportunity.Payment_Terms__c,
                    Opportunity.Freight_Terms__c,
                    Opportunity.Site_Address__c,
                    Opportunity.Expected_Order_Date__c,
                    Opportunity.Inspection_Involved__c,
                    Opportunity.Inspection_By__c,
                    Opportunity.Freight_Remarks_if_Any__c,
                    CreatedBy.Name,
                    CreatedBy.Title,
                    CreatedBy.MobilePhone,
                    CreatedBy.Email
            FROM Quote
            WHERE Id = :quoteId
            LIMIT 1
        ];
        
        // ── 2. Query QuoteLineItem ──────────────────────────────────
        List<QuoteLineItem> oliList = [
            SELECT  Id,
                    Product2.Name,
                    Product2.Description,
                    Conductor__c,
                    Core__c,
                    Product_Description__c,
                    Section_Header_Text__c,
                    Color__c,
                    UOM__c,
                    Quantity,
                    ListPrice__c,
                    Product_Discount__c,
                    UnitPrice,
                    TotalPrice,
                    SortOrder,
                    Description
            FROM QuoteLineItem
            WHERE QuoteId = :quoteId
            ORDER BY SortOrder ASC NULLS LAST
        ];

        // ── 3. Group by Product_Description__c ─────────────────────
        Map<String, SectionGroup> sectionMap   = new Map<String, SectionGroup>();
        List<String>              sectionOrder = new List<String>();
        Integer                   secCounter   = 1;
        grandTotal = 0;
        
        for (QuoteLineItem oli : oliList) {
            
            String sectionKey = String.isNotBlank(oli.Product_Description__c)
                ? oli.Product_Description__c
                : (String.isNotBlank(oli.Description)
                ? oli.Description
                : 'General');
            
            if (!sectionMap.containsKey(sectionKey)) {
                SectionGroup grp = new SectionGroup(secCounter, sectionKey);
                sectionMap.put(sectionKey, grp);
                sectionOrder.add(sectionKey);
                secCounter++;
            }
            
            SectionGroup grp    = sectionMap.get(sectionKey);
            Integer      secNum = grp.sectionNum;
            Integer      lineNo = grp.lines.size() + 1;
            
            String serial = secNum + '.' + (lineNo < 10 ? '0' : '') + lineNo;
            
            String coreVal      = String.isNotBlank(oli.Core__c)      ? oli.Core__c.trim()      : '';
            String conductorVal = String.isNotBlank(oli.Conductor__c) ? oli.Conductor__c.trim() : '';
            String descriptionText = '';
            
            if (String.isNotBlank(coreVal) && String.isNotBlank(conductorVal)) {
                descriptionText = coreVal + ' X ' + conductorVal + ' SQMM';
            } else if (String.isNotBlank(coreVal)) {
                descriptionText = coreVal;
            } else {
                descriptionText = oli.Product2.Name;
            }
            
            LineItemWrapper w    = new LineItemWrapper();
            w.serialNo           = serial;
            w.description        = descriptionText;
            w.qty                = oli.Quantity            != null ? oli.Quantity            : 0;
            w.uom                = 'Mtr';
            w.color              = String.isNotBlank(oli.Color__c)  ? oli.Color__c : 'Black';
            w.lpPerMtr           = oli.ListPrice__c        != null ? oli.ListPrice__c        : 0;
            w.discPercent        = oli.Product_Discount__c != null ? oli.Product_Discount__c : 0;
            w.unitRatePerMtr     = oli.UnitPrice           != null ? oli.UnitPrice           : 0;
            w.totalAmount        = oli.TotalPrice          != null ? oli.TotalPrice          : 0;
            
            grp.lines.add(w);
            grp.subTotal += w.totalAmount;
            grandTotal   += w.totalAmount;
        }
        
        // ── 4. Build ordered list ───────────────────────────────────
        groups = new List<SectionGroup>();
        for (String key : sectionOrder) {
            groups.add(sectionMap.get(key));
        }
    }
}