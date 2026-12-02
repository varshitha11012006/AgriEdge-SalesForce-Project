public class OrderEmailSender {

    public static void sendOrderEmails(Set<Id> orderIds) {

        if (orderIds == null || orderIds.isEmpty()) {
            return;
        }

        List<AgriEdge_Order__c> orders = [
            SELECT Id, Name, Customer__c,
                   Order_Status__c, Total_Amount__c,
                   Payment_Status__c, Shipping_Address__c,
                   CreatedDate, Discounted_Total__c
            FROM AgriEdge_Order__c
            WHERE Id IN :orderIds
            AND Customer__c != null
        ];

        Set<Id> accountIds = new Set<Id>();

        for (AgriEdge_Order__c orderRecord : orders) {
            accountIds.add(orderRecord.Customer__c);
        }

        List<Contact> contacts = [
            SELECT Id, Name, Email, AccountId
            FROM Contact
            WHERE AccountId IN :accountIds
            AND Email != null
        ];

        Map<Id, List<Contact>> contactsByAccount =
            new Map<Id, List<Contact>>();

        for (Contact con : contacts) {
            if (!contactsByAccount.containsKey(con.AccountId)) {
                contactsByAccount.put(
                    con.AccountId,
                    new List<Contact>()
                );
            }

            contactsByAccount.get(con.AccountId).add(con);
        }

        List<Messaging.SingleEmailMessage> emails =
            new List<Messaging.SingleEmailMessage>();

        for (AgriEdge_Order__c orderRecord : orders) {

            List<Contact> customerContacts =
                contactsByAccount.get(orderRecord.Customer__c);

            if (customerContacts == null) {
                continue;
            }

            for (Contact con : customerContacts) {

                Messaging.SingleEmailMessage email =
                    new Messaging.SingleEmailMessage();

                email.setToAddresses(new String[] { con.Email });
                email.setSubject('Order Details - ' + orderRecord.Name);

                String body =
                    '<h2>Order Details</h2>' +
                    '<p>Hello ' + con.Name + ',</p>' +
                    '<p>Your order information is below:</p>' +
                    '<p><b>Order:</b> ' + orderRecord.Name + '</p>' +
                    '<p><b>Status:</b> ' + orderRecord.Order_Status__c + '</p>' +
                    '<p><b>Total Amount:</b> ' + orderRecord.Total_Amount__c + '</p>' +
                    '<p><b>Payment Status:</b> ' + orderRecord.Payment_Status__c + '</p>' +
                    '<p><b>Shipping Address:</b> ' + orderRecord.Shipping_Address__c + '</p>' +
                    '<p><b>Discounted Total:</b> ' + orderRecord.Discounted_Total__c + '</p>' +
                    '<p>Thank you for choosing AgriEdge!</p>';

                email.setHtmlBody(body);
                emails.add(email);
            }
        }

        
if (!emails.isEmpty()) {
    Messaging.SendEmailResult[] results =
        Messaging.sendEmail(emails, false);

    for (Integer i = 0; i < results.size(); i++) {
        if (results[i].isSuccess()) {
            System.debug('Email sent successfully');
        } else {
            for (Messaging.SendEmailError err :
                 results[i].getErrors()) {
                System.debug('EMAIL ERROR: ' + err.getMessage());
            }
        }
    }
}

    }
}