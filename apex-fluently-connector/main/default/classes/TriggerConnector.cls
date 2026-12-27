/**
 * Copyright (c) 2026 Beyond The Cloud Sp. z o.o. (BeyondTheCloud.Dev)
 * Licensed under the MIT License (https://github.com/beyond-the-cloud-dev/trigger-lib/blob/main/LICENSE)
 *
 * v1.4.0
 *
 * PMD False Positives:
 * - AvoidGlobalModifier: Callers in another namespace reach only global classes
 **/
@SuppressWarnings('PMD.AvoidGlobalModifier')
global inherited sharing class TriggerConnector implements Callable, TriggerOrchestrator.Connector {
    private static final Map<String, Action> ACTIONS = new Map<String, Action>{ 'describe' => new Describe(), 'describeHandlers' => new DescribeHandlers() };
    private static final String NAMESPACE = TriggerOrchestrator.class.getName().removeEnd('TriggerOrchestrator').removeEnd('.');
    private static final String ORG_NAMESPACE_PREFIX = TriggerConnector.class.getName().removeEnd('TriggerConnector');
    private static final Map<String, SObjectField> CONTEXT_NAME_TO_FIELD = new Map<String, SObjectField>{
        'BeforeInsert' => TriggerHandler__mdt.BeforeInsert__c,
        'AfterInsert' => TriggerHandler__mdt.AfterInsert__c,
        'BeforeUpdate' => TriggerHandler__mdt.BeforeUpdate__c,
        'AfterUpdate' => TriggerHandler__mdt.AfterUpdate__c,
        'BeforeDelete' => TriggerHandler__mdt.BeforeDelete__c,
        'AfterDelete' => TriggerHandler__mdt.AfterDelete__c,
        'AfterUndelete' => TriggerHandler__mdt.AfterUndelete__c
    };
    private static final List<String> ROLES = new List<String>{ 'Populator', 'Validator', 'Writer', 'Dispatcher' };
    private static final List<String> ADD_ONS = new List<String>{
        'ParentQuery',
        'PriorParentQuery',
        'RelatedQuery',
        'RecordsProvider',
        'OwnUnitOfWork',
        'Bypassable',
        'RecursionGuard',
        'Finalizer',
        'ContinueOnError'
    };

    private interface Action {
        Object run();
    }

    global Object call(String action, Map<String, Object> args) {
        Action handler = ACTIONS.get(action);

        if (handler == null) {
            throw new IllegalArgumentException('TriggerConnector does not know action "' + action + '". Known actions: ' + String.join(ACTIONS.keySet(), ', '));
        }

        return JSON.serialize(handler.run());
    }

    private class Describe implements Action {
        public Object run() {
            return new Map<String, Object>{
                'namespace' => NAMESPACE,
                'actions' => ACTIONS.keySet(),
                'objects' => new Map<String, String>{
                    'TriggerHandler__mdt' => String.valueOf(TriggerHandler__mdt.SObjectType),
                    'TriggerObject__mdt' => String.valueOf(TriggerObject__mdt.SObjectType)
                }
            };
        }
    }

    private class DescribeHandlers implements Action {
        public Object run() {
            Map<String, SObjectInfo> sObjectTypeToInfo = new Map<String, SObjectInfo>();
            Map<String, Set<String>> classNameToInterfaceNames = classNameToInterfaceNames();
            List<TriggerHandler__mdt> triggerHandlers = triggerHandlers();

            for (String contextName : CONTEXT_NAME_TO_FIELD.keySet()) {
                for (TriggerHandler__mdt triggerHandler : triggerHandlers) {
                    TriggerObject__mdt triggerObject = (TriggerObject__mdt) triggerHandler.getSObject(CONTEXT_NAME_TO_FIELD.get(contextName));

                    if (triggerObject == null) {
                        continue;
                    }

                    String sObjectType = triggerObject.ObjectAPIName__c.trim();
                    SObjectInfo info = sObjectTypeToInfo.get(sObjectType) ?? new SObjectInfo(triggerObject);

                    info.addHandler(contextName, handlerInfoOf(triggerHandler, contextName, classNameToInterfaceNames));

                    sObjectTypeToInfo.put(sObjectType, info);
                }
            }

            return new Map<String, Object>{ 'sObjectTypeToInfo' => sObjectTypeToInfo };
        }
    }

    private class SObjectInfo {
        public Boolean bypass;
        public String bypassPermission;
        public Map<String, List<Object>> contextNameToHandlers = new Map<String, List<Object>>();

        public SObjectInfo(TriggerObject__mdt triggerObject) {
            this.bypass = triggerObject.Bypass__c;
            this.bypassPermission = triggerObject.BypassPermission__c;
        }

        public void addHandler(String contextName, Map<String, Object> handlerInfo) {
            List<Object> handlers = this.contextNameToHandlers.get(contextName) ?? new List<Object>();

            handlers.add(handlerInfo);

            this.contextNameToHandlers.put(contextName, handlers);
        }
    }

    private static Map<String, Object> handlerInfoOf(TriggerHandler__mdt triggerHandler, String contextName, Map<String, Set<String>> classNameToInterfaceNames) {
        Set<String> interfaceNames = classNameToInterfaceNames.get(keyOf(triggerHandler.ApexClassName__c)) ?? new Set<String>();

        return new Map<String, Object>{
            'apexClassName' => triggerHandler.ApexClassName__c.trim(),
            'role' => roleOf(interfaceNames, contextName),
            'addOns' => addOnsOf(interfaceNames, contextName),
            'order' => triggerHandler.Order__c,
            'bypass' => triggerHandler.Bypass__c,
            'bypassPermission' => triggerHandler.BypassPermission__c,
            'description' => triggerHandler.Description__c,
            'developerName' => triggerHandler.DeveloperName
        };
    }

    private static String roleOf(Set<String> interfaceNames, String contextName) {
        for (String role : ROLES) {
            if (interfaceNames.contains(contextName + '.' + role)) {
                return role;
            }
        }

        return null;
    }

    private static List<String> addOnsOf(Set<String> interfaceNames, String contextName) {
        List<String> addOns = new List<String>();

        for (String addOn : ADD_ONS) {
            if (interfaceNames.contains(contextName + '.' + addOn)) {
                addOns.add(addOn);
            }
        }

        return addOns;
    }

    private static Map<String, Set<String>> classNameToInterfaceNames() {
        Map<String, Set<String>> classNameToInterfaceNames = new Map<String, Set<String>>();

        for (ApexTypeImplementor implementor : implementors()) {
            String className = keyOf(nameOf(implementor));
            Set<String> interfaceNames = classNameToInterfaceNames.get(className) ?? new Set<String>();

            interfaceNames.add(implementor.InterfaceName);

            classNameToInterfaceNames.put(className, interfaceNames);
        }

        return classNameToInterfaceNames;
    }

    private static List<ApexTypeImplementor> implementors() {
        return SOQL.of(ApexTypeImplementor.SObjectType)
            .with(ApexTypeImplementor.ClassName, ApexTypeImplementor.ClassNamespacePrefix, ApexTypeImplementor.InterfaceName)
            .whereAre(SOQL.Filter.with(ApexTypeImplementor.InterfaceName).isIn(getTriggerLibInterfaces()))
            .whereAre(SOQL.Filter.with(ApexTypeImplementor.InterfaceNamespacePrefix).equal(NAMESPACE))
            .whereAre(SOQL.Filter.with(ApexTypeImplementor.IsConcrete).isTrue())
            .systemMode()
            .toList();
    }

    private List<String> getTriggerLibInterfaces() {
        List<String> interfaceNames = new List<String>();

        for (String contextName : CONTEXT_NAME_TO_FIELD.keySet()) {
            for (String role : ROLES) {
                interfaceNames.add(contextName + '.' + role);
            }

            for (String addOn : ADD_ONS) {
                interfaceNames.add(contextName + '.' + addOn);
            }
        }

        return interfaceNames;
    }

    private static List<TriggerHandler__mdt> triggerHandlers() {
        return SOQL.of(TriggerHandler__mdt.SObjectType)
            .with(TriggerHandler__mdt.DeveloperName, TriggerHandler__mdt.ApexClassName__c, TriggerHandler__mdt.Order__c)
            .with(TriggerHandler__mdt.Bypass__c, TriggerHandler__mdt.BypassPermission__c, TriggerHandler__mdt.Description__c)
            .with('BeforeInsert__r', TriggerObject__mdt.ObjectAPIName__c, TriggerObject__mdt.Bypass__c, TriggerObject__mdt.BypassPermission__c)
            .with('AfterInsert__r', TriggerObject__mdt.ObjectAPIName__c, TriggerObject__mdt.Bypass__c, TriggerObject__mdt.BypassPermission__c)
            .with('BeforeUpdate__r', TriggerObject__mdt.ObjectAPIName__c, TriggerObject__mdt.Bypass__c, TriggerObject__mdt.BypassPermission__c)
            .with('AfterUpdate__r', TriggerObject__mdt.ObjectAPIName__c, TriggerObject__mdt.Bypass__c, TriggerObject__mdt.BypassPermission__c)
            .with('BeforeDelete__r', TriggerObject__mdt.ObjectAPIName__c, TriggerObject__mdt.Bypass__c, TriggerObject__mdt.BypassPermission__c)
            .with('AfterDelete__r', TriggerObject__mdt.ObjectAPIName__c, TriggerObject__mdt.Bypass__c, TriggerObject__mdt.BypassPermission__c)
            .with('AfterUndelete__r', TriggerObject__mdt.ObjectAPIName__c, TriggerObject__mdt.Bypass__c, TriggerObject__mdt.BypassPermission__c)
            .orderBy(TriggerHandler__mdt.Order__c)
            .orderBy(TriggerHandler__mdt.ApexClassName__c)
            .systemMode()
            .toList();
    }

    private static String nameOf(ApexTypeImplementor implementor) {
        return String.isBlank(implementor.ClassNamespacePrefix) ? implementor.ClassName : implementor.ClassNamespacePrefix + '.' + implementor.ClassName;
    }

    private static String keyOf(String className) {
        return className.trim().removeStartIgnoreCase(ORG_NAMESPACE_PREFIX).toLowerCase();
    }
}
