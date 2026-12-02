trigger OrderPaymentStatusTriggers on AgriEdge_Order__c (after update) {

    Set<Id> paidOrderIds = new Set<Id>();

    for (AgriEdge_Order__c orderRecord : Trigger.new) {

        AgriEdge_Order__c oldOrder =
            Trigger.oldMap.get(orderRecord.Id);

        if (orderRecord.Payment_Status__c == 'Paid' &&
            oldOrder.Payment_Status__c != 'Paid' &&
            orderRecord.Customer__c != null) {

            paidOrderIds.add(orderRecord.Id);
        }
    }

    if (!paidOrderIds.isEmpty()) {
        OrderEmailSender.sendOrderEmails(paidOrderIds);
    }
}