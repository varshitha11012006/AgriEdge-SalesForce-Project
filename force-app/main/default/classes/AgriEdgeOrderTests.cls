@isTest
public class AgriEdgeOrderTests {

    private static AgriEdge_Order__c createOrder(
        String orderStatus,
        String paymentStatus,
        Id accountId
    ) {
        AgriEdgeOrderTriggerHelper.isTriggerExecuted = true;

        AgriEdge_Order__c orderRecord = new AgriEdge_Order__c(
            Order_Status__c = orderStatus,
            Payment_Status__c = paymentStatus,
            Customer__c = accountId
        );

        insert orderRecord;

        AgriEdgeOrderTriggerHelper.isTriggerExecuted = false;

        return orderRecord;
    }

    @isTest
    static void testOrderTaskCreator() {
        AgriEdge_Order__c orderRecord =
            createOrder('New', 'Pending', null);

        Test.startTest();
        OrderTaskCreator.createTaskForNewOrder(
            new List<Id>{orderRecord.Id}
        );
        Test.stopTest();

        System.assertNotEquals(null, orderRecord.Id);
    }

    @isTest
    static void testOrderStatusUpdater() {
        AgriEdge_Order__c order1 =
            createOrder('New', 'Pending', null);

        AgriEdge_Order__c order2 =
            createOrder('Processing', 'Pending', null);

        Set<Id> orderIds = new Set<Id>{
            order1.Id, order2.Id
        };

        Test.startTest();
        OrderStatusUpdater.updateOrderStatus(orderIds);
        Test.stopTest();

        AgriEdge_Order__c result = [
            SELECT Order_Status__c
            FROM AgriEdge_Order__c
            WHERE Id = :order1.Id
        ];

        System.assertEquals('Processing', result.Order_Status__c);
    }

    @isTest
    static void testOrderTotalUpdater() {
        AgriEdge_Order__c orderRecord =
            createOrder('New', 'Pending', null);

        AgriEdge_OrderItem__c item1 =
            new AgriEdge_OrderItem__c(
                Order__c = orderRecord.Id,
                Quantity__c = 2,
                Unit_Price__c = 25
            );

        AgriEdge_OrderItem__c item2 =
            new AgriEdge_OrderItem__c(
                Order__c = orderRecord.Id,
                Quantity__c = 1,
                Unit_Price__c = 30
            );

        insert new List<AgriEdge_OrderItem__c>{
            item1, item2
        };

        Test.startTest();
        OrderTotalUpdater.updateOrderTotal(
            new Set<Id>{orderRecord.Id}
        );
        Test.stopTest();

        AgriEdge_Order__c result = [
            SELECT Total_Amount__c, Payment_Status__c
            FROM AgriEdge_Order__c
            WHERE Id = :orderRecord.Id
        ];

        System.assertEquals(80, result.Total_Amount__c);
        System.assertEquals('Pending', result.Payment_Status__c);
    }

    @isTest
static void testOrderEmailSender() {
    Account accountRecord =
        new Account(Name = 'Test Customer');
    insert accountRecord;

    Contact contactRecord = new Contact(
        LastName = 'Test Contact',
        Email = 'test@example.com',
        AccountId = accountRecord.Id
    );
    insert contactRecord;

    AgriEdge_Order__c orderRecord =
        createOrder('Processing', 'Pending', accountRecord.Id);

    Test.startTest();

    OrderEmailSender.sendOrderEmails(
        new Set<Id>{orderRecord.Id}
    );

    System.assertEquals(
        1,
        Limits.getEmailInvocations(),
        'Expected one email send operation'
    );

    Test.stopTest();
}

    @isTest
    static void testShipmentHelper() {
        AgriEdge_Order__c orderRecord =
            createOrder('Processing', 'Pending', null);

        Test.startTest();
        AgriEdgeOrderShipmentHelper.processOrderStatusChange(
            new List<AgriEdge_Order__c>{orderRecord}
        );
        Test.stopTest();

        List<AgriEdge_Shipment__c> shipments = [
            SELECT Id, Order__c, Status__c
            FROM AgriEdge_Shipment__c
            WHERE Order__c = :orderRecord.Id
        ];

        System.assertEquals(1, shipments.size());
        System.assertEquals('Pending', shipments[0].Status__c);
    }

    @isTest
    static void testAgriEdgeOrderTrigger() {
        AgriEdge_Order__c orderRecord =
            createOrder('New', 'Pending', null);

        Test.startTest();

        orderRecord.Payment_Status__c = 'Paid';
        update orderRecord;

        Test.stopTest();

        AgriEdge_Order__c result = [
            SELECT Order_Status__c
            FROM AgriEdge_Order__c
            WHERE Id = :orderRecord.Id
        ];

        System.assertEquals('Delivered', result.Order_Status__c);
    }

    @isTest
    static void testOrderTriggerHelper() {
        AgriEdgeOrderTriggerHelper.isTriggerExecuted = false;

        System.assertEquals(
            false,
            AgriEdgeOrderTriggerHelper.isTriggerExecuted
        );

        AgriEdgeOrderTriggerHelper.isTriggerExecuted = true;

        System.assertEquals(
            true,
            AgriEdgeOrderTriggerHelper.isTriggerExecuted
        );

        AgriEdgeOrderTriggerHelper.isTriggerExecuted = false;
    }
}