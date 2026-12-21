public with sharing class QuoteSPAEmailController {

    // =====================================================
    // SEND EMAIL
    // =====================================================

    @AuraEnabled
    public static void sendQuoteEmail(
        String quoteId,
        String toAddresses,
        String ccAddresses,
        String subject,
        String body
    ) {

        try {

            // -------------------------------------------------
            // Fetch Quote from Opportunity
            // -------------------------------------------------

            List<Quote> quoteList = [

                SELECT Id,
                       QuoteNumber,
                       Name,
                       Account.Name,
                       OwnerId,
                       Owner.Email

                FROM Quote

                WHERE OpportunityId = :quoteId

                LIMIT 1
            ];

            if (quoteList.isEmpty()) {

                throw new AuraHandledException(
                    'No Quote found for this Opportunity.'
                );
            }

            Quote q = quoteList[0];

            // -------------------------------------------------
            // Generate PDF
            // -------------------------------------------------

            PageReference pdfPage = Page.QuoteSPAPDF;

            // IMPORTANT FIX
            pdfPage.getParameters().put('id', q.Id);

            Blob pdfBlob;

            if (Test.isRunningTest()) {

                pdfBlob =
                    Blob.valueOf('FAKE_PDF_FOR_TEST');

            } else {

                pdfBlob =
                    pdfPage.getContentAsPDF();
            }

            // -------------------------------------------------
            // Email Setup
            // -------------------------------------------------

            Messaging.SingleEmailMessage mail =
                new Messaging.SingleEmailMessage();

            // -----------------------------
            // TO Addresses
            // -----------------------------

            List<String> toList =
                new List<String>();

            for (String addr :
                 toAddresses.split(',')) {

                String trimmed =
                    addr.trim();

                if (String.isNotBlank(trimmed)) {

                    toList.add(trimmed);
                }
            }

            mail.setToAddresses(toList);

            // -----------------------------
            // CC Addresses
            // -----------------------------

            if (String.isNotBlank(ccAddresses)) {

                List<String> ccList =
                    new List<String>();

                for (String addr :
                     ccAddresses.split(',')) {

                    String trimmed =
                        addr.trim();

                    if (String.isNotBlank(trimmed)) {

                        ccList.add(trimmed);
                    }
                }

                mail.setCcAddresses(ccList);
            }

            // -----------------------------
            // Subject & Body
            // -----------------------------

            mail.setSubject(subject);

            mail.setHtmlBody(body);

            mail.setSaveAsActivity(true);

            // -------------------------------------------------
            // Attach PDF
            // -------------------------------------------------

            Messaging.EmailFileAttachment attachment =
                new Messaging.EmailFileAttachment();

            attachment.setFileName(
                'Quote_' + q.QuoteNumber + '.pdf'
            );

            attachment.setBody(pdfBlob);

            attachment.setContentType(
                'application/pdf'
            );

            mail.setFileAttachments(

                new List<Messaging.EmailFileAttachment>{
                    attachment
                }
            );

            // -------------------------------------------------
            // Send Email
            // -------------------------------------------------

            Messaging.sendEmail(

                new List<Messaging.SingleEmailMessage>{
                    mail
                }
            );

        }
        catch (Exception e) {

            throw new AuraHandledException(
                'Email failed: ' + e.getMessage()
            );
        }
    }

    // =====================================================
    // LOAD DEFAULT VALUES
    // =====================================================

    @AuraEnabled(cacheable=true)
    public static Map<String, String>
    getQuoteEmailDefaults(String quoteId) {

        List<Quote> quoteList = [

            SELECT Id,
                   QuoteNumber,
                   Name,
                   Account.Name,
                   Opportunity.Name,
                   Owner.Email,
                   CreatedBy.Email

            FROM Quote

            WHERE OpportunityId = :quoteId

            LIMIT 1
        ];

        if (quoteList.isEmpty()) {

            throw new AuraHandledException(
                'No Quote found for this Opportunity.'
            );
        }

        Quote q = quoteList[0];

        Map<String, String> defaults =
            new Map<String, String>();

        defaults.put(
            'subject',
            'Special Price Offer - '
            + q.QuoteNumber
            + ' | '
            + q.Account.Name
        );

        defaults.put(
            'ownerEmail',
            q.Owner.Email
        );

        defaults.put(
            'accountName',
            q.Account.Name
        );

        defaults.put(
            'quoteNumber',
            q.QuoteNumber
        );

        defaults.put(
            'oppName',
            q.Opportunity.Name
        );

        return defaults;
    }
}