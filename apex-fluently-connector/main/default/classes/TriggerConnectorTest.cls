/**
 * @description Tests for the TriggerConnector class.
 * Copyright (c) 2026 Beyond The Cloud Sp. z o.o. (BeyondTheCloud.Dev)
 * Licensed under the MIT License (https://github.com/beyond-the-cloud-dev/trigger-lib/blob/main/LICENSE)
 *
 * v1.4.0
 *
 * PMD False Positives:
 * - ApexUnitTestClassShouldHaveRunAs: The lib does not branch on the running user, so running as one proves nothing
 **/
@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveRunAs')
@IsTest(IsParallel=true testFor='ApexClass:TriggerConnector')
private class TriggerConnectorTest {
    @IsTest
    static void markedAsConnector() {
        // Test
        Callable connector = callable();

        // Verify
        Assert.isInstanceOfType(connector, TriggerOrchestrator.Connector.class, 'TriggerConnector should be marked with the TriggerOrchestrator.Connector interface.');
    }

    @IsTest
    static void describe() {
        // Setup
        String prefix = TriggerHandler__mdt.SObjectType.getDescribe(SObjectDescribeOptions.DEFERRED).getName().removeEnd('TriggerHandler__mdt');

        // Test
        Map<String, Object> result = call('describe', null);

        // Verify
        Assert.areEqual(new List<Object>{ 'describe', 'describeHandlers' }, result.get('actions'), 'The actions should match the expected ones.');
        Assert.areEqual(prefix.removeEnd('__'), result.get('namespace'), 'The namespace should be the one Trigger Lib runs in.');
        Assert.areEqual(
            new Map<String, Object>{ 'TriggerHandler__mdt' => prefix + 'TriggerHandler__mdt', 'TriggerObject__mdt' => prefix + 'TriggerObject__mdt' },
            result.get('objects'),
            'Each custom metadata type should map to its API name.'
        );
    }

    @IsTest
    static void describeWithUnknownArguments() {
        // Test
        Map<String, Object> result = call('describe', new Map<String, Object>{ 'addedInALaterVersion' => true });

        // Verify
        Assert.areEqual(call('describe', null), result, 'Unknown arguments should be ignored.');
    }

    @IsTest
    static void unknownActionException() {
        // Setup
        Exception callableException = null;

        // Test
        try {
            callable().call('deleteEverything', null);
        } catch (Exception e) {
            callableException = e;
        }

        // Verify
        Assert.isInstanceOfType(callableException, IllegalArgumentException.class, 'An unknown action should be rejected with an IllegalArgumentException.');
        Assert.areEqual(
            'TriggerConnector does not know action "deleteEverything". Known actions: describe, describeHandlers',
            callableException.getMessage(),
            'The exception message should match the expected one.'
        );
    }

    @IsTest
    static void describeHandlers() {
        // Setup
        SOQL.mock(ApexTypeImplementor.SObjectType)
            .thenReturn(
                new List<ApexTypeImplementor>{
                    implementor(null, 'AccountRatingPopulator', 'BeforeInsert.Populator'),
                    implementor(null, 'AccountRatingPopulator', 'BeforeInsert.ParentQuery'),
                    implementor('acme', 'InvoiceTaskWriter', 'AfterInsert.Writer')
                }
            );
        SOQL.mock(TriggerHandler__mdt.SObjectType)
            .thenReturn(
                new List<TriggerHandler__mdt>{
                    new TriggerHandler__mdt(
                        DeveloperName = 'InvoiceTaskWriter_AfterInsert',
                        ApexClassName__c = 'acme.InvoiceTaskWriter',
                        Order__c = 10,
                        AfterInsert__r = new TriggerObject__mdt(ObjectAPIName__c = 'Invoice__c', Bypass__c = true)
                    ),
                    new TriggerHandler__mdt(
                        DeveloperName = 'AccountRatingPopulator_BeforeInsert',
                        ApexClassName__c = 'AccountRatingPopulator',
                        Order__c = 20,
                        Bypass__c = true,
                        BypassPermission__c = 'Bypass_Account_Rating',
                        Description__c = 'Sets Rating from AnnualRevenue.',
                        BeforeInsert__r = new TriggerObject__mdt(ObjectAPIName__c = 'Account', BypassPermission__c = 'Bypass_Account')
                    )
                }
            );

        // Test
        Map<String, Object> result = call('describeHandlers', null);

        // Verify
        Assert.areEqual(
            new Map<String, Object>{
                'Account' => new Map<String, Object>{
                    'bypass' => false,
                    'bypassPermission' => 'Bypass_Account',
                    'contextNameToHandlers' => new Map<String, Object>{
                        'BeforeInsert' => new List<Object>{
                            new Map<String, Object>{
                                'apexClassName' => 'AccountRatingPopulator',
                                'role' => 'Populator',
                                'addOns' => new List<Object>{ 'ParentQuery' },
                                'order' => 20,
                                'bypass' => true,
                                'bypassPermission' => 'Bypass_Account_Rating',
                                'description' => 'Sets Rating from AnnualRevenue.',
                                'developerName' => 'AccountRatingPopulator_BeforeInsert'
                            }
                        }
                    }
                },
                'Invoice__c' => new Map<String, Object>{
                    'bypass' => true,
                    'bypassPermission' => null,
                    'contextNameToHandlers' => new Map<String, Object>{
                        'AfterInsert' => new List<Object>{
                            new Map<String, Object>{
                                'apexClassName' => 'acme.InvoiceTaskWriter',
                                'role' => 'Writer',
                                'addOns' => new List<Object>(),
                                'order' => 10,
                                'bypass' => false,
                                'bypassPermission' => null,
                                'description' => null,
                                'developerName' => 'InvoiceTaskWriter_AfterInsert'
                            }
                        }
                    }
                }
            },
            result.get('sObjectTypeToInfo'),
            'Each object should list its handlers by context.'
        );
    }

    @IsTest
    static void describeHandlersInEveryContext() {
        // Setup
        SOQL.mock(ApexTypeImplementor.SObjectType)
            .thenReturn(
                new List<ApexTypeImplementor>{
                    implementor(null, 'AccountRatingPopulator', 'BeforeInsert.Populator'),
                    implementor(null, 'AccountWelcomeTaskWriter', 'AfterInsert.Writer'),
                    implementor(null, 'AccountDemotionValidator', 'BeforeUpdate.Validator'),
                    implementor(null, 'AccountSyncDispatcher', 'AfterUpdate.Dispatcher'),
                    implementor(null, 'AccountDeletionValidator', 'BeforeDelete.Validator'),
                    implementor(null, 'AccountArchiveWriter', 'AfterDelete.Writer'),
                    implementor(null, 'AccountRestoreDispatcher', 'AfterUndelete.Dispatcher')
                }
            );
        SOQL.mock(TriggerHandler__mdt.SObjectType)
            .thenReturn(
                new List<TriggerHandler__mdt>{
                    new TriggerHandler__mdt(ApexClassName__c = 'AccountRatingPopulator', BeforeInsert__r = new TriggerObject__mdt(ObjectAPIName__c = 'Account')),
                    new TriggerHandler__mdt(ApexClassName__c = 'AccountWelcomeTaskWriter', AfterInsert__r = new TriggerObject__mdt(ObjectAPIName__c = 'Account')),
                    new TriggerHandler__mdt(ApexClassName__c = 'AccountDemotionValidator', BeforeUpdate__r = new TriggerObject__mdt(ObjectAPIName__c = 'Account')),
                    new TriggerHandler__mdt(ApexClassName__c = 'AccountSyncDispatcher', AfterUpdate__r = new TriggerObject__mdt(ObjectAPIName__c = 'Account')),
                    new TriggerHandler__mdt(ApexClassName__c = 'AccountDeletionValidator', BeforeDelete__r = new TriggerObject__mdt(ObjectAPIName__c = 'Account')),
                    new TriggerHandler__mdt(ApexClassName__c = 'AccountArchiveWriter', AfterDelete__r = new TriggerObject__mdt(ObjectAPIName__c = 'Account')),
                    new TriggerHandler__mdt(ApexClassName__c = 'AccountRestoreDispatcher', AfterUndelete__r = new TriggerObject__mdt(ObjectAPIName__c = 'Account'))
                }
            );

        // Test
        Map<String, List<HandlerInfo>> contextNameToHandlers = describedHandlers().sObjectTypeToInfo.get('Account').contextNameToHandlers;

        // Verify
        Assert.areEqual('Populator', contextNameToHandlers.get('BeforeInsert')[0].role, 'The before insert role should match the expected one.');
        Assert.areEqual('Writer', contextNameToHandlers.get('AfterInsert')[0].role, 'The after insert role should match the expected one.');
        Assert.areEqual('Validator', contextNameToHandlers.get('BeforeUpdate')[0].role, 'The before update role should match the expected one.');
        Assert.areEqual('Dispatcher', contextNameToHandlers.get('AfterUpdate')[0].role, 'The after update role should match the expected one.');
        Assert.areEqual('Validator', contextNameToHandlers.get('BeforeDelete')[0].role, 'The before delete role should match the expected one.');
        Assert.areEqual('Writer', contextNameToHandlers.get('AfterDelete')[0].role, 'The after delete role should match the expected one.');
        Assert.areEqual('Dispatcher', contextNameToHandlers.get('AfterUndelete')[0].role, 'The after undelete role should match the expected one.');
    }

    @IsTest
    static void describeHandlersWithEveryAddOn() {
        // Setup
        SOQL.mock(ApexTypeImplementor.SObjectType)
            .thenReturn(
                new List<ApexTypeImplementor>{
                    implementor(null, 'AccountSyncWriter', 'AfterUpdate.Writer'),
                    implementor(null, 'AccountSyncWriter', 'AfterUpdate.ParentQuery'),
                    implementor(null, 'AccountSyncWriter', 'AfterUpdate.PriorParentQuery'),
                    implementor(null, 'AccountSyncWriter', 'AfterUpdate.RelatedQuery'),
                    implementor(null, 'AccountSyncWriter', 'AfterUpdate.RecordsProvider'),
                    implementor(null, 'AccountSyncWriter', 'AfterUpdate.OwnUnitOfWork'),
                    implementor(null, 'AccountSyncWriter', 'AfterUpdate.Bypassable'),
                    implementor(null, 'AccountSyncWriter', 'AfterUpdate.RecursionGuard'),
                    implementor(null, 'AccountSyncWriter', 'AfterUpdate.Finalizer'),
                    implementor(null, 'AccountSyncWriter', 'AfterUpdate.ContinueOnError')
                }
            );
        SOQL.mock(TriggerHandler__mdt.SObjectType)
            .thenReturn(new TriggerHandler__mdt(ApexClassName__c = 'AccountSyncWriter', AfterUpdate__r = new TriggerObject__mdt(ObjectAPIName__c = 'Account')));

        // Test
        Map<String, List<HandlerInfo>> contextNameToHandlers = describedHandlers().sObjectTypeToInfo.get('Account').contextNameToHandlers;

        // Verify
        Assert.areEqual(
            new List<String>{
                'ParentQuery',
                'PriorParentQuery',
                'RelatedQuery',
                'RecordsProvider',
                'OwnUnitOfWork',
                'Bypassable',
                'RecursionGuard',
                'Finalizer',
                'ContinueOnError'
            },
            contextNameToHandlers.get('AfterUpdate')[0].addOns,
            'The add-ons should match the expected ones.'
        );
    }

    @IsTest
    static void describeHandlersWithTwoRolesInOneContext() {
        // Setup
        SOQL.mock(ApexTypeImplementor.SObjectType)
            .thenReturn(
                new List<ApexTypeImplementor>{
                    implementor(null, 'AccountSync', 'BeforeInsert.Validator'),
                    implementor(null, 'AccountSync', 'BeforeInsert.Populator'),
                    implementor(null, 'AccountSync', 'AfterInsert.Dispatcher'),
                    implementor(null, 'AccountSync', 'AfterInsert.Writer'),
                    implementor(null, 'AccountSync', 'BeforeDelete.Writer'),
                    implementor(null, 'AccountSync', 'BeforeDelete.Validator')
                }
            );
        SOQL.mock(TriggerHandler__mdt.SObjectType)
            .thenReturn(
                new List<TriggerHandler__mdt>{
                    new TriggerHandler__mdt(ApexClassName__c = 'AccountSync', BeforeInsert__r = new TriggerObject__mdt(ObjectAPIName__c = 'Account')),
                    new TriggerHandler__mdt(ApexClassName__c = 'AccountSync', AfterInsert__r = new TriggerObject__mdt(ObjectAPIName__c = 'Account')),
                    new TriggerHandler__mdt(ApexClassName__c = 'AccountSync', BeforeDelete__r = new TriggerObject__mdt(ObjectAPIName__c = 'Account'))
                }
            );

        // Test
        Map<String, List<HandlerInfo>> contextNameToHandlers = describedHandlers().sObjectTypeToInfo.get('Account').contextNameToHandlers;

        // Verify
        Assert.areEqual('Populator', contextNameToHandlers.get('BeforeInsert')[0].role, 'The before insert role should be the one Trigger Lib runs.');
        Assert.areEqual('Writer', contextNameToHandlers.get('AfterInsert')[0].role, 'The after insert role should be the one Trigger Lib runs.');
        Assert.areEqual('Validator', contextNameToHandlers.get('BeforeDelete')[0].role, 'The before delete role should be the one Trigger Lib runs.');
    }

    @IsTest
    static void describeHandlersWithInterfaceListedTwice() {
        // Setup
        SOQL.mock(ApexTypeImplementor.SObjectType)
            .thenReturn(
                new List<ApexTypeImplementor>{
                    implementor(null, 'AccountRatingPopulator', 'BeforeInsert.Populator'),
                    implementor(null, 'AccountRatingPopulator', 'BeforeInsert.ParentQuery'),
                    implementor(null, 'AccountRatingPopulator', 'BeforeInsert.ParentQuery')
                }
            );
        SOQL.mock(TriggerHandler__mdt.SObjectType)
            .thenReturn(new TriggerHandler__mdt(ApexClassName__c = 'AccountRatingPopulator', BeforeInsert__r = new TriggerObject__mdt(ObjectAPIName__c = 'Account')));

        // Test
        Map<String, List<HandlerInfo>> contextNameToHandlers = describedHandlers().sObjectTypeToInfo.get('Account').contextNameToHandlers;

        // Verify
        Assert.areEqual(new List<String>{ 'ParentQuery' }, contextNameToHandlers.get('BeforeInsert')[0].addOns, 'The add-on should be listed once.');
    }

    @IsTest
    static void describeHandlersWithTwoHandlersInOneContext() {
        // Setup
        SOQL.mock(ApexTypeImplementor.SObjectType).thenReturn(new List<ApexTypeImplementor>());
        SOQL.mock(TriggerHandler__mdt.SObjectType)
            .thenReturn(
                new List<TriggerHandler__mdt>{
                    new TriggerHandler__mdt(ApexClassName__c = 'AccountRatingPopulator', Order__c = 10, BeforeInsert__r = new TriggerObject__mdt(ObjectAPIName__c = 'Account')),
                    new TriggerHandler__mdt(ApexClassName__c = 'AccountParentValidator', Order__c = 20, BeforeInsert__r = new TriggerObject__mdt(ObjectAPIName__c = 'Account'))
                }
            );

        // Test
        Map<String, List<HandlerInfo>> contextNameToHandlers = describedHandlers().sObjectTypeToInfo.get('Account').contextNameToHandlers;

        // Verify
        Assert.areEqual('AccountRatingPopulator', contextNameToHandlers.get('BeforeInsert')[0].apexClassName, 'The first handler should match the expected one.');
        Assert.areEqual('AccountParentValidator', contextNameToHandlers.get('BeforeInsert')[1].apexClassName, 'The second handler should match the expected one.');
    }

    @IsTest
    static void describeHandlersWithHandlerOnTwoObjects() {
        // Setup
        SOQL.mock(ApexTypeImplementor.SObjectType).thenReturn(new List<ApexTypeImplementor>());
        SOQL.mock(TriggerHandler__mdt.SObjectType)
            .thenReturn(
                new List<TriggerHandler__mdt>{
                    new TriggerHandler__mdt(ApexClassName__c = 'AuditTrailWriter', Order__c = 10, AfterInsert__r = new TriggerObject__mdt(ObjectAPIName__c = 'Account')),
                    new TriggerHandler__mdt(ApexClassName__c = 'AuditTrailWriter', Order__c = 50, AfterInsert__r = new TriggerObject__mdt(ObjectAPIName__c = 'Contact'))
                }
            );

        // Test
        Map<String, SObjectInfo> sObjectTypeToInfo = describedHandlers().sObjectTypeToInfo;

        // Verify
        Assert.areEqual(10, sObjectTypeToInfo.get('Account').contextNameToHandlers.get('AfterInsert')[0].order, 'The order on Account should match the expected one.');
        Assert.areEqual(50, sObjectTypeToInfo.get('Contact').contextNameToHandlers.get('AfterInsert')[0].order, 'The order on Contact should match the expected one.');
    }

    @IsTest
    static void describeHandlersWithMissingClass() {
        // Setup
        SOQL.mock(ApexTypeImplementor.SObjectType).thenReturn(new List<ApexTypeImplementor>());
        SOQL.mock(TriggerHandler__mdt.SObjectType)
            .thenReturn(new TriggerHandler__mdt(ApexClassName__c = 'DeletedPopulator', BeforeInsert__r = new TriggerObject__mdt(ObjectAPIName__c = 'Account')));

        // Test
        Map<String, List<HandlerInfo>> contextNameToHandlers = describedHandlers().sObjectTypeToInfo.get('Account').contextNameToHandlers;

        // Verify
        Assert.isNull(contextNameToHandlers.get('BeforeInsert')[0].role, 'The missing class should be listed without a role.');
    }

    @IsTest
    static void describeHandlersInContextWithoutRole() {
        // Setup
        SOQL.mock(ApexTypeImplementor.SObjectType).thenReturn(implementor(null, 'AccountRatingPopulator', 'BeforeInsert.Populator'));
        SOQL.mock(TriggerHandler__mdt.SObjectType)
            .thenReturn(new TriggerHandler__mdt(ApexClassName__c = 'AccountRatingPopulator', BeforeUpdate__r = new TriggerObject__mdt(ObjectAPIName__c = 'Account')));

        // Test
        Map<String, List<HandlerInfo>> contextNameToHandlers = describedHandlers().sObjectTypeToInfo.get('Account').contextNameToHandlers;

        // Verify
        Assert.isNull(contextNameToHandlers.get('BeforeUpdate')[0].role, 'The role of another context should not be listed.');
    }

    @IsTest
    static void describeHandlersWithNamesInDifferentCase() {
        // Setup
        SOQL.mock(ApexTypeImplementor.SObjectType).thenReturn(implementor(null, 'AccountRatingPopulator', 'BeforeInsert.Populator'));
        SOQL.mock(TriggerHandler__mdt.SObjectType)
            .thenReturn(new TriggerHandler__mdt(ApexClassName__c = ' accountRATINGpopulator ', BeforeInsert__r = new TriggerObject__mdt(ObjectAPIName__c = ' Account ')));

        // Test
        Map<String, List<HandlerInfo>> contextNameToHandlers = describedHandlers().sObjectTypeToInfo.get('Account').contextNameToHandlers;

        // Verify
        Assert.areEqual('Populator', contextNameToHandlers.get('BeforeInsert')[0].role, 'The role should match the expected one.');
        Assert.areEqual('accountRATINGpopulator', contextNameToHandlers.get('BeforeInsert')[0].apexClassName, 'The class name should be the one in the record.');
    }

    @IsTest
    static void describeHandlersInOrgNamespace() {
        // Setup
        SOQL.mock(ApexTypeImplementor.SObjectType)
            .thenReturn(implementor(TriggerConnectorTest.class.getName().removeEnd('TriggerConnectorTest').removeEnd('.'), 'AccountRatingPopulator', 'BeforeInsert.Populator'));
        SOQL.mock(TriggerHandler__mdt.SObjectType)
            .thenReturn(new TriggerHandler__mdt(ApexClassName__c = 'AccountRatingPopulator', BeforeInsert__r = new TriggerObject__mdt(ObjectAPIName__c = 'Account')));

        // Test
        Map<String, List<HandlerInfo>> contextNameToHandlers = describedHandlers().sObjectTypeToInfo.get('Account').contextNameToHandlers;

        // Verify
        Assert.areEqual('Populator', contextNameToHandlers.get('BeforeInsert')[0].role, 'A record can name a class of the org without its namespace.');
    }

    @IsTest
    static void describeHandlersWithoutRecords() {
        // Setup
        SOQL.mock(ApexTypeImplementor.SObjectType).thenReturn(implementor(null, 'AccountRatingPopulator', 'BeforeInsert.Populator'));
        SOQL.mock(TriggerHandler__mdt.SObjectType).thenReturn(new List<TriggerHandler__mdt>());

        // Test
        Map<String, Object> result = call('describeHandlers', null);

        // Verify
        Assert.areEqual(new Map<String, Object>{ 'sObjectTypeToInfo' => new Map<String, Object>() }, result, 'A class without a record should not be listed.');
    }

    @IsTest
    static void describeHandlersNotMocked() {
        // Test
        Map<String, Object> result = call('describeHandlers', null);

        // Verify
        Assert.areEqual(new Set<String>{ 'sObjectTypeToInfo' }, result.keySet(), 'The queries should run.');
    }

    private static ApexTypeImplementor implementor(String classNamespacePrefix, String className, String interfaceName) {
        return (ApexTypeImplementor) JSON.deserialize(
            JSON.serialize(new Map<String, Object>{ 'ClassNamespacePrefix' => classNamespacePrefix, 'ClassName' => className, 'InterfaceName' => interfaceName }),
            ApexTypeImplementor.class
        );
    }

    private static DescribedHandlers describedHandlers() {
        return (DescribedHandlers) JSON.deserialize((String) callable().call('describeHandlers', null), DescribedHandlers.class);
    }

    private static Map<String, Object> call(String action, Map<String, Object> args) {
        return (Map<String, Object>) JSON.deserializeUntyped((String) callable().call(action, args));
    }

    private static Callable callable() {
        return (Callable) Type.forName('TriggerConnector').newInstance();
    }

    private class DescribedHandlers {
        public Map<String, SObjectInfo> sObjectTypeToInfo;
    }

    private class SObjectInfo {
        public Map<String, List<HandlerInfo>> contextNameToHandlers;
    }

    private class HandlerInfo {
        public String apexClassName;
        public String role;
        public List<String> addOns;
        public Decimal order;
    }
}
