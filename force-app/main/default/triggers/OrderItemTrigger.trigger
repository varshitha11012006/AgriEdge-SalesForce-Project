trigger OrderItemTrigger on AgriEdge_OrderItem__c (after insert, after update) {

    Set<Id> orderIds = new Set<Id>();

    for (AgriEdge_OrderItem__c item : Trigger.new) {
        if (item.Order__c != null) {
            orderIds.add(item.Order__c);
        }
    }

    if (Trigger.isUpdate) {
        for (AgriEdge_OrderItem__c oldItem : Trigger.old) {
            if (oldItem.Order__c != null) {
                orderIds.add(oldItem.Order__c);
            }
        }
    }

    if (!orderIds.isEmpty()) {
        OrderStatusUpdater.updateOrderStatus(orderIds);
        OrderTotalUpdater.updateOrderTotal(orderIds);
    }
}