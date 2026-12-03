@IsTest(testFor='ApexClass:AccountSyncDispatcher')
private class AccountSyncDispatcherTest {
    @IsTest
    static void dispatchOnAfterInsertWhenTargetSystemIsNotAvailable() {
        // Setup
        AccountSyncDispatcher.isTargetSystemAvailable = false;

        // Test
        EventBus.publish(new AccountSyncRequested__e(AccountId__c = new TriggerTypes.RandomIdGenerator().get(Account.SObjectType)));
        Test.getEventBus().deliver();

        // Verify
        EventBusSubscriber subscriber = [SELECT Retries FROM EventBusSubscriber WHERE Topic = 'AccountSyncRequested__e' AND Type = 'ApexTrigger'];

        Assert.areEqual(1, subscriber.Retries, 'The retry request should reach the platform.');
    }
}
