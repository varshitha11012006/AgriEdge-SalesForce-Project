public class OrderTotalUpdater {

    public static void updateOrderTotal(Set<Id> orderIds) {

        if (orderIds == null || orderIds.isEmpty()) {
            return;
        }

        List<AggregateResult> results = [
            SELECT Order__c, SUM(Total_Price__c) totalAmount
            FROM AgriEdge_OrderItem__c
            WHERE Order__c IN :orderIds
            GROUP BY Order__c
        ];

        Map<Id, Decimal> orderTotals = new Map<Id, Decimal>();

        for (AggregateResult result : results) {
            orderTotals.put(
                (Id) result.get('Order__c'),
                (Decimal) result.get('totalAmount')
            );
        }

        List<AgriEdge_Order__c> ordersToUpdate = [
            SELECT Id, Total_Amount__c, Payment_Status__c
            FROM AgriEdge_Order__c
            WHERE Id IN :orderIds
        ];

        for (AgriEdge_Order__c orderRecord : ordersToUpdate) {

            Decimal total = orderTotals.containsKey(orderRecord.Id)
                ? orderTotals.get(orderRecord.Id)
                : 0;

            orderRecord.Total_Amount__c = total;

            orderRecord.Payment_Status__c =
                total > 0 ? 'Pending' : 'Paid';
        }

        if (!ordersToUpdate.isEmpty()) {
            update ordersToUpdate;
        }
    }
}