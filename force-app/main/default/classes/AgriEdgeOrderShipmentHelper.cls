public class AgriEdgeOrderShipmentHelper {

    public static void processOrderStatusChange(
        List<AgriEdge_Order__c> updatedOrders
    ) {
        if (updatedOrders == null || updatedOrders.isEmpty()) {
            return;
        }

        Set<Id> orderIds = new Set<Id>();

        for (AgriEdge_Order__c orderRecord : updatedOrders) {
            orderIds.add(orderRecord.Id);
        }

        Map<Id, AgriEdge_Shipment__c> existingShipments =
            new Map<Id, AgriEdge_Shipment__c>();

        for (AgriEdge_Shipment__c shipment : [
            SELECT Id, Order__c, Status__c
            FROM AgriEdge_Shipment__c
            WHERE Order__c IN :orderIds
        ]) {
            existingShipments.put(shipment.Order__c, shipment);
        }

        Map<Id, List<AgriEdge_OrderItem__c>> existingOrderItems =
            new Map<Id, List<AgriEdge_OrderItem__c>>();

        for (AgriEdge_OrderItem__c item : [
            SELECT Id, Order__c
            FROM AgriEdge_OrderItem__c
            WHERE Order__c IN :orderIds
        ]) {
            if (!existingOrderItems.containsKey(item.Order__c)) {
                existingOrderItems.put(
                    item.Order__c,
                    new List<AgriEdge_OrderItem__c>()
                );
            }

            existingOrderItems.get(item.Order__c).add(item);
        }

        List<AgriEdge_Order__c> ordersToUpdate =
            new List<AgriEdge_Order__c>();

        List<AgriEdge_Shipment__c> shipmentsToInsert =
            new List<AgriEdge_Shipment__c>();

        List<AgriEdge_Shipment__c> shipmentsToUpdate =
            new List<AgriEdge_Shipment__c>();

        List<AgriEdge_OrderItem__c> orderItemsToDelete =
            new List<AgriEdge_OrderItem__c>();

        List<AgriEdge_Shipment__c> shipmentsToDelete =
            new List<AgriEdge_Shipment__c>();

        for (AgriEdge_Order__c orderRecord : updatedOrders) {

            String targetStatus = orderRecord.Order_Status__c;

            if (orderRecord.Payment_Status__c == 'Paid') {
                targetStatus = 'Delivered';
            }
            else if (orderRecord.Payment_Status__c == 'Pending') {
                targetStatus = 'Processing';
            }
            else if (orderRecord.Payment_Status__c == 'Failed') {
                targetStatus = 'Canceled';
            }

            if (targetStatus != orderRecord.Order_Status__c) {
                ordersToUpdate.add(new AgriEdge_Order__c(
                    Id = orderRecord.Id,
                    Order_Status__c = targetStatus
                ));
            }

            if (targetStatus == 'Processing' &&
                !existingShipments.containsKey(orderRecord.Id)) {

                shipmentsToInsert.add(new AgriEdge_Shipment__c(
                    Order__c = orderRecord.Id,
                    Tracking_Number__c = 'TEST_' + orderRecord.Id,
                    Status__c = 'Pending'
                ));
            }
            else if (
                targetStatus == 'Shipped' ||
                targetStatus == 'Delivered'
            ) {
                if (existingShipments.containsKey(orderRecord.Id)) {

                    AgriEdge_Shipment__c shipment =
                        existingShipments.get(orderRecord.Id);

                    String shipmentStatus =
                        targetStatus == 'Shipped'
                        ? 'In Transit'
                        : 'Delivered';

                    if (shipment.Status__c != shipmentStatus) {
                        shipment.Status__c = shipmentStatus;
                        shipmentsToUpdate.add(shipment);
                    }
                }
            }

            if (targetStatus == 'Canceled') {

                if (existingOrderItems.containsKey(orderRecord.Id)) {
                    orderItemsToDelete.addAll(
                        existingOrderItems.get(orderRecord.Id)
                    );
                }

                if (existingShipments.containsKey(orderRecord.Id)) {
                    shipmentsToDelete.add(
                        existingShipments.get(orderRecord.Id)
                    );
                }
            }
        }

        if (!ordersToUpdate.isEmpty()) {
            update ordersToUpdate;
        }

        if (!shipmentsToInsert.isEmpty()) {
            insert shipmentsToInsert;
        }

        if (!shipmentsToUpdate.isEmpty()) {
            update shipmentsToUpdate;
        }

        if (!orderItemsToDelete.isEmpty()) {
            delete orderItemsToDelete;
        }

        if (!shipmentsToDelete.isEmpty()) {
            delete shipmentsToDelete;
        }
    }
}