/**
 * Copyright (c) 2026 Beyond The Cloud Sp. z o.o. (BeyondTheCloud.Dev)
 * Licensed under the MIT License (https://github.com/beyond-the-cloud-dev/trigger-lib/blob/main/LICENSE)
 *
 * v1.1.0
 *
 * PMD False Positives:
 * - ExcessiveClassLength: It is a library and we tried to put everything into ONE class
 * - NcssTypeCount: It is a library and we tried to put everything into ONE class
 * - NcssMethodCount: Parent enrichment resolves the new and the old side in one pass to keep it to a single query
 * - CyclomaticComplexity: Dispatch has to branch over all seven trigger contexts
 * - StdCyclomaticComplexity: Dispatch has to branch over all seven trigger contexts
 * - CognitiveComplexity: Dispatch has to branch over all seven trigger contexts
 * - AvoidNonRestrictiveQueries: The bypass configuration is custom metadata, it is read once and does not count against SOQL limits
 * - FieldDeclarationsShouldBeAtStart: Developer who uses lib should see what's important at start
 **/
@SuppressWarnings(
    'PMD.ExcessiveClassLength,PMD.NcssTypeCount,PMD.NcssMethodCount,PMD.CyclomaticComplexity,PMD.StdCyclomaticComplexity,PMD.CognitiveComplexity,PMD.AvoidNonRestrictiveQueries,PMD.FieldDeclarationsShouldBeAtStart'
)
public with sharing class TriggerOrchestrator {
    public interface BeforeInsert {
        List<BeforeInsert.Handler> beforeInsertHandlers();
    }

    public interface AfterInsert {
        List<AfterInsert.Handler> afterInsertHandlers();
    }

    public interface BeforeUpdate {
        List<BeforeUpdate.Handler> beforeUpdateHandlers();
    }

    public interface AfterUpdate {
        List<AfterUpdate.Handler> afterUpdateHandlers();
    }

    public interface BeforeDelete {
        List<BeforeDelete.Handler> beforeDeleteHandlers();
    }

    public interface AfterDelete {
        List<AfterDelete.Handler> afterDeleteHandlers();
    }

    public interface AfterUndelete {
        List<AfterUndelete.Handler> afterUndeleteHandlers();
    }

    public interface Logger {
        void log(TriggerOrchestrator.Error error);
        void flush();
    }

    public interface Error {
        String getHandlerName();
        SObjectType getSObjectType();
        System.Exception getException();
        System.TriggerOperation getOperation();
        Set<Id> getRecordIds();
    }

    public interface Connector {
    }

    // Deprecated: use runFromMetadata() instead.
    public static void run(Object orchestrator) {
        new TriggerOrchestrator(orchestrator).run();
    }

    public static void runFromMetadata() {
        new TriggerOrchestrator(new MetadataOrchestrator((Trigger.new ?? Trigger.old)?.getSObjectType())).run();
    }

    public static Bypassable bypass() {
        return TriggerOrchestrator.triggerBypass;
    }

    public interface Bypassable {
        Bypassable sObject(SObjectType sObjectType);
        Bypassable orchestrator(System.Type orchestrator);
        Bypassable handler(System.Type handler);
        void all();
        Bypassable clearFor(SObjectType sObjectType);
        Bypassable clearFor(System.Type handlerOrOrchestrator);
        void clear();
    }

    @TestVisible
    private static Mockable mock() {
        return TriggerOrchestrator.triggerMock;
    }

    @TestVisible
    private static void runTestFor(Object handler) {
        TriggerOrchestrator.triggerMock.nextContextFor(handler).run(handler);
    }

    @TestVisible
    private interface Mockable {
        BeforeInsertMockable beforeInsertFor(System.Type handlerOrOrchestratorType);
        AfterInsertMockable afterInsertFor(System.Type handlerOrOrchestratorType);
        BeforeUpdateMockable beforeUpdateFor(System.Type handlerOrOrchestratorType);
        AfterUpdateMockable afterUpdateFor(System.Type handlerOrOrchestratorType);
        BeforeDeleteMockable beforeDeleteFor(System.Type handlerOrOrchestratorType);
        AfterDeleteMockable afterDeleteFor(System.Type handlerOrOrchestratorType);
        AfterUndeleteMockable afterUndeleteFor(System.Type handlerOrOrchestratorType);
        Mockable permission(String permissionName);
        Results retrieveResultsFor(System.Type handlerOrOrchestratorType);
    }

    public interface BeforeInsertMockable {
        BeforeInsertMockable with(SObject row);
        BeforeInsertMockable with(List<SObject> rows);
        BeforeInsertMockable withParent(SObjectField lookupField, SObject parent);
        BeforeInsertMockable withParent(SObjectField lookupField, List<SObject> parents);
        BeforeInsertMockable withRelated(String providerName, SObject row);
        BeforeInsertMockable withRelated(String providerName, List<SObject> rows);
    }

    public interface AfterInsertMockable {
        AfterInsertMockable with(SObject row);
        AfterInsertMockable with(List<SObject> rows);
        AfterInsertMockable withParent(SObjectField lookupField, SObject parent);
        AfterInsertMockable withParent(SObjectField lookupField, List<SObject> parents);
        AfterInsertMockable withRelated(String providerName, SObject row);
        AfterInsertMockable withRelated(String providerName, List<SObject> rows);
    }

    public interface BeforeUpdateMockable {
        BeforeUpdateMockable with(SObject newRow, SObject oldRow);
        BeforeUpdateMockable with(List<SObject> newRows, List<SObject> oldRows);
        BeforeUpdateMockable withParent(SObjectField lookupField, SObject parent);
        BeforeUpdateMockable withParent(SObjectField lookupField, List<SObject> parents);
        BeforeUpdateMockable withRelated(String providerName, SObject row);
        BeforeUpdateMockable withRelated(String providerName, List<SObject> rows);
    }

    public interface AfterUpdateMockable {
        AfterUpdateMockable with(SObject newRow, SObject oldRow);
        AfterUpdateMockable with(List<SObject> newRows, List<SObject> oldRows);
        AfterUpdateMockable withParent(SObjectField lookupField, SObject parent);
        AfterUpdateMockable withParent(SObjectField lookupField, List<SObject> parents);
        AfterUpdateMockable withRelated(String providerName, SObject row);
        AfterUpdateMockable withRelated(String providerName, List<SObject> rows);
    }

    public interface BeforeDeleteMockable {
        BeforeDeleteMockable with(SObject row);
        BeforeDeleteMockable with(List<SObject> rows);
        BeforeDeleteMockable withParent(SObjectField lookupField, SObject parent);
        BeforeDeleteMockable withParent(SObjectField lookupField, List<SObject> parents);
        BeforeDeleteMockable withRelated(String providerName, SObject row);
        BeforeDeleteMockable withRelated(String providerName, List<SObject> rows);
    }

    public interface AfterDeleteMockable {
        AfterDeleteMockable with(SObject row);
        AfterDeleteMockable with(List<SObject> rows);
        AfterDeleteMockable withParent(SObjectField lookupField, SObject parent);
        AfterDeleteMockable withParent(SObjectField lookupField, List<SObject> parents);
        AfterDeleteMockable withRelated(String providerName, SObject row);
        AfterDeleteMockable withRelated(String providerName, List<SObject> rows);
    }

    public interface AfterUndeleteMockable {
        AfterUndeleteMockable with(SObject row);
        AfterUndeleteMockable with(List<SObject> rows);
        AfterUndeleteMockable withParent(SObjectField lookupField, SObject parent);
        AfterUndeleteMockable withParent(SObjectField lookupField, List<SObject> parents);
        AfterUndeleteMockable withRelated(String providerName, SObject row);
        AfterUndeleteMockable withRelated(String providerName, List<SObject> rows);
    }

    public interface Results {
        DML.OperationResult insertsOf(SObjectType objectType);
        DML.OperationResult updatesOf(SObjectType objectType);
        DML.OperationResult upsertsOf(SObjectType objectType);
        DML.OperationResult deletesOf(SObjectType objectType);
        DML.OperationResult undeletesOf(SObjectType objectType);
        DML.OperationResult mergesOf(SObjectType objectType);
        DML.OperationResult eventsOf(SObjectType objectType);
    }

    // Implementations

    @TestVisible
    private static TriggerLogger triggerLogger = new TriggerLogger();
    private static RunCounter runCounter = new RunCounter();
    private static TriggerMock triggerMock = new TriggerMock();
    private static TriggerStack triggerStack = new TriggerStack();
    private static TriggerBypass triggerBypass = new TriggerBypass();
    private static MetadataBypass metadataBypass = new MetadataBypass();
    private static FeatureManagement featureManagement = new FeatureManagement();

    @TestVisible
    private TriggerContext context;
    public Object orchestrator;
    public ParentLoader parentLoader;
    public UnitOfWork sharedUnitOfWork;

    @TestVisible
    private TriggerOrchestrator(Object orchestrator) {
        this.orchestrator = orchestrator;
        this.context = new TriggerContext();
        this.parentLoader = new ParentLoader(this.context);
        this.sharedUnitOfWork = new UnitOfWork(this.parentLoader);
    }

    @TestVisible
    private void run() {
        Operation operation;

        try {
            if (this.context.triggerOperation == null) {
                throw new TriggerTypes.TriggerLibException('Called outside of a trigger context.');
            }

            if (TriggerOrchestrator.triggerBypass.isRunBypassed(this)) {
                return;
            }

            if (TriggerOrchestrator.metadataBypass.isSObjectTriggerBypassed(this.context)) {
                return;
            }

            if (this.context.triggerOperation == System.TriggerOperation.BEFORE_INSERT && this.orchestrator instanceof TriggerOrchestrator.BeforeInsert) {
                operation = new BeforeInsert.Operation();
            } else if (this.context.triggerOperation == System.TriggerOperation.AFTER_INSERT && this.orchestrator instanceof TriggerOrchestrator.AfterInsert) {
                operation = new AfterInsert.Operation();
            } else if (this.context.triggerOperation == System.TriggerOperation.BEFORE_UPDATE && this.orchestrator instanceof TriggerOrchestrator.BeforeUpdate) {
                operation = new BeforeUpdate.Operation();
            } else if (this.context.triggerOperation == System.TriggerOperation.AFTER_UPDATE && this.orchestrator instanceof TriggerOrchestrator.AfterUpdate) {
                operation = new AfterUpdate.Operation();
            } else if (this.context.triggerOperation == System.TriggerOperation.BEFORE_DELETE && this.orchestrator instanceof TriggerOrchestrator.BeforeDelete) {
                operation = new BeforeDelete.Operation();
            } else if (this.context.triggerOperation == System.TriggerOperation.AFTER_DELETE && this.orchestrator instanceof TriggerOrchestrator.AfterDelete) {
                operation = new AfterDelete.Operation();
            } else if (this.context.triggerOperation == System.TriggerOperation.AFTER_UNDELETE && this.orchestrator instanceof TriggerOrchestrator.AfterUndelete) {
                operation = new AfterUndelete.Operation();
            } else {
                return;
            }

            TriggerOrchestrator.triggerStack.push(operation);

            operation.execute(this);
        } finally {
            this.finalizeTransactionChunk(operation);
        }
    }

    private void finalizeTransactionChunk(Operation operation) {
        if (operation == null) {
            return;
        }

        TriggerOrchestrator.triggerStack.popLast();

        if (TriggerOrchestrator.triggerStack.isMainTransactionChunkCompleted()) {
            TriggerOrchestrator.triggerLogger.flush();
        }
    }

    private class TriggerContext {
        public System.TriggerOperation triggerOperation = Trigger.operationType;

        public List<SObject> newRecords = Trigger.new;
        public List<SObject> oldRecords = Trigger.old;

        public SObjectType sObjectType {
            get {
                if (this.sObjectType == null) {
                    this.sObjectType = (this.newRecords ?? this.oldRecords)?.getSObjectType();
                }
                return this.sObjectType;
            }
            private set;
        }

        public List<TriggerTypes.TriggerRecord> triggerRecords {
            get {
                if (this.triggerRecords == null) {
                    this.triggerRecords = TriggerTypes.toTriggerRecords(this.triggerOperation, this.newRecords, this.oldRecords);
                }
                return this.triggerRecords;
            }
            private set;
        }
    }

    private class TriggerBypass implements Bypassable {
        private Set<String> bypassed = new Set<String>();

        public Bypassable sObject(SObjectType sObjectType) {
            this.bypassed.add(sObjectType.toString().toLowerCase());
            return this;
        }

        public Bypassable orchestrator(System.Type orchestratorType) {
            this.bypassed.add(orchestratorType.getName().toLowerCase());
            return this;
        }

        public Bypassable handler(System.Type handlerType) {
            this.bypassed.add(handlerType.getName().toLowerCase());
            return this;
        }

        public void all() {
            this.bypassed.add('ALL');
        }

        public Bypassable clearFor(SObjectType sObjectType) {
            this.bypassed.remove(sObjectType.toString().toLowerCase());
            return this;
        }

        public Bypassable clearFor(System.Type handlerOrOrchestratorType) {
            this.bypassed.remove(handlerOrOrchestratorType.getName().toLowerCase());
            return this;
        }

        public void clear() {
            this.bypassed.clear();
        }

        public Boolean isRunBypassed(TriggerOrchestrator orchestrator) {
            return this.bypassed.contains('ALL') ||
                this.bypassed.contains(orchestrator.context.sObjectType?.toString()?.toLowerCase()) ||
                this.bypassed.contains(orchestrator.orchestrator?.toString()?.substringBefore(':')?.toLowerCase());
        }

        public Boolean isHandlerBypassed(String handlerName) {
            return this.bypassed.contains('ALL') || this.bypassed.contains(handlerName.toLowerCase());
        }
    }

    @TestVisible
    private class MetadataBypass {
        private Map<String, ObjectMetadata> metadataByObjectName = this.resolveObjectMetadata();

        public Boolean isSObjectTriggerBypassed(TriggerContext context) {
            TriggerObject__mdt objectMetadata = this.metadataByObjectName.get(context.sObjectType.toString().toLowerCase())?.objectRow;

            return (objectMetadata?.Bypass__c ?? false) || this.hasBypassPermission(objectMetadata?.BypassPermission__c);
        }

        public Boolean isHandlerBypassed(TriggerContext context, String handlerName) {
            return this.isHandlerBypassed(this.metadataByObjectName.get(context.sObjectType.toString().toLowerCase())?.getHandlerRow(context.triggerOperation, handlerName));
        }

        public Boolean isHandlerBypassed(TriggerHandler__mdt handlerMetadata) {
            return (handlerMetadata?.Bypass__c ?? false) || this.hasBypassPermission(handlerMetadata?.BypassPermission__c);
        }

        public List<TriggerHandler__mdt> getHandlerRows(SObjectType sObjectType, System.TriggerOperation triggerOperation) {
            return this.metadataByObjectName.get(sObjectType.toString().toLowerCase())?.getHandlerRows(triggerOperation) ?? new List<TriggerHandler__mdt>();
        }

        private Boolean hasBypassPermission(String permissionName) {
            if (String.isBlank(permissionName)) {
                return false;
            }

            return TriggerOrchestrator.featureManagement.checkPermission(permissionName.trim());
        }

        private Map<String, ObjectMetadata> resolveObjectMetadata() {
            Map<Id, ObjectMetadata> metadataByObjectId = new Map<Id, ObjectMetadata>();
            Map<String, ObjectMetadata> metadataByObjectName = new Map<String, ObjectMetadata>();

            for (
                TriggerObject__mdt triggerObject : (List<TriggerObject__mdt>) SOQL.of(TriggerObject__mdt.SObjectType)
                    .with(TriggerObject__mdt.ObjectAPIName__c, TriggerObject__mdt.Bypass__c, TriggerObject__mdt.BypassPermission__c)
                    .systemMode()
                    .mockId('TriggerObject__mdt')
                    .toList()
            ) {
                ObjectMetadata objectMetadata = new ObjectMetadata(triggerObject);

                metadataByObjectId.put(triggerObject.Id, objectMetadata);
                metadataByObjectName.put(triggerObject.ObjectAPIName__c.trim().toLowerCase(), objectMetadata);
            }

            for (
                TriggerHandler__mdt handlerRow : (List<TriggerHandler__mdt>) SOQL.of(TriggerHandler__mdt.SObjectType)
                    .with(TriggerHandler__mdt.ApexClassName__c, TriggerHandler__mdt.Bypass__c, TriggerHandler__mdt.BypassPermission__c, TriggerHandler__mdt.Order__c)
                    .with(TriggerHandler__mdt.BeforeInsert__c, TriggerHandler__mdt.AfterInsert__c, TriggerHandler__mdt.BeforeUpdate__c, TriggerHandler__mdt.AfterUpdate__c)
                    .with(TriggerHandler__mdt.BeforeDelete__c, TriggerHandler__mdt.AfterDelete__c, TriggerHandler__mdt.AfterUndelete__c)
                    .orderBy(TriggerHandler__mdt.Order__c)
                    .orderBy(TriggerHandler__mdt.ApexClassName__c)
                    .systemMode()
                    .mockId('TriggerHandler__mdt')
                    .toList()
            ) {
                metadataByObjectId.get(handlerRow.BeforeInsert__c)?.addHandlerRow(System.TriggerOperation.BEFORE_INSERT, handlerRow);
                metadataByObjectId.get(handlerRow.AfterInsert__c)?.addHandlerRow(System.TriggerOperation.AFTER_INSERT, handlerRow);
                metadataByObjectId.get(handlerRow.BeforeUpdate__c)?.addHandlerRow(System.TriggerOperation.BEFORE_UPDATE, handlerRow);
                metadataByObjectId.get(handlerRow.AfterUpdate__c)?.addHandlerRow(System.TriggerOperation.AFTER_UPDATE, handlerRow);
                metadataByObjectId.get(handlerRow.BeforeDelete__c)?.addHandlerRow(System.TriggerOperation.BEFORE_DELETE, handlerRow);
                metadataByObjectId.get(handlerRow.AfterDelete__c)?.addHandlerRow(System.TriggerOperation.AFTER_DELETE, handlerRow);
                metadataByObjectId.get(handlerRow.AfterUndelete__c)?.addHandlerRow(System.TriggerOperation.AFTER_UNDELETE, handlerRow);
            }

            return metadataByObjectName;
        }
    }

    @TestVisible
    private class ObjectMetadata {
        public TriggerObject__mdt objectRow;
        private Map<System.TriggerOperation, List<TriggerHandler__mdt>> handlerRowsByOperation = new Map<System.TriggerOperation, List<TriggerHandler__mdt>>();
        private Map<System.TriggerOperation, Map<String, TriggerHandler__mdt>> handlerRowByNameByOperation = new Map<System.TriggerOperation, Map<String, TriggerHandler__mdt>>();

        public ObjectMetadata(TriggerObject__mdt objectRow) {
            this.objectRow = objectRow;
        }

        public List<TriggerHandler__mdt> getHandlerRows(System.TriggerOperation triggerOperation) {
            return this.handlerRowsByOperation.get(triggerOperation) ?? new List<TriggerHandler__mdt>();
        }

        public TriggerHandler__mdt getHandlerRow(System.TriggerOperation triggerOperation, String handlerName) {
            return this.handlerRowByNameByOperation.get(triggerOperation)?.get(handlerName.toLowerCase());
        }

        public void addHandlerRow(System.TriggerOperation triggerOperation, TriggerHandler__mdt handlerRow) {
            String handlerName = handlerRow.ApexClassName__c.trim().toLowerCase();

            if (!this.handlerRowsByOperation.containsKey(triggerOperation)) {
                this.handlerRowsByOperation.put(triggerOperation, new List<TriggerHandler__mdt>());
                this.handlerRowByNameByOperation.put(triggerOperation, new Map<String, TriggerHandler__mdt>());
            }

            this.handlerRowsByOperation.get(triggerOperation).add(handlerRow);
            this.handlerRowByNameByOperation.get(triggerOperation).put(handlerName, handlerRow);

            if (handlerName.contains('.')) {
                this.handlerRowByNameByOperation.get(triggerOperation).put(handlerName.substringAfterLast('.'), handlerRow);
            }
        }
    }

    @TestVisible
    private class MetadataOrchestrator implements TriggerOrchestrator.BeforeInsert, TriggerOrchestrator.AfterInsert, TriggerOrchestrator.BeforeUpdate, TriggerOrchestrator.AfterUpdate, TriggerOrchestrator.BeforeDelete, TriggerOrchestrator.AfterDelete, TriggerOrchestrator.AfterUndelete {
        private SObjectType sObjectType;

        public MetadataOrchestrator(SObjectType sObjectType) {
            this.sObjectType = sObjectType;
        }

        public List<BeforeInsert.Handler> beforeInsertHandlers() {
            List<BeforeInsert.Handler> handlers = new List<BeforeInsert.Handler>();

            for (Object handler : this.newHandlers(System.TriggerOperation.BEFORE_INSERT, BeforeInsert.Handler.class)) {
                handlers.add((BeforeInsert.Handler) handler);
            }

            return handlers;
        }

        public List<AfterInsert.Handler> afterInsertHandlers() {
            List<AfterInsert.Handler> handlers = new List<AfterInsert.Handler>();

            for (Object handler : this.newHandlers(System.TriggerOperation.AFTER_INSERT, AfterInsert.Handler.class)) {
                handlers.add((AfterInsert.Handler) handler);
            }

            return handlers;
        }

        public List<BeforeUpdate.Handler> beforeUpdateHandlers() {
            List<BeforeUpdate.Handler> handlers = new List<BeforeUpdate.Handler>();

            for (Object handler : this.newHandlers(System.TriggerOperation.BEFORE_UPDATE, BeforeUpdate.Handler.class)) {
                handlers.add((BeforeUpdate.Handler) handler);
            }

            return handlers;
        }

        public List<AfterUpdate.Handler> afterUpdateHandlers() {
            List<AfterUpdate.Handler> handlers = new List<AfterUpdate.Handler>();

            for (Object handler : this.newHandlers(System.TriggerOperation.AFTER_UPDATE, AfterUpdate.Handler.class)) {
                handlers.add((AfterUpdate.Handler) handler);
            }

            return handlers;
        }

        public List<BeforeDelete.Handler> beforeDeleteHandlers() {
            List<BeforeDelete.Handler> handlers = new List<BeforeDelete.Handler>();

            for (Object handler : this.newHandlers(System.TriggerOperation.BEFORE_DELETE, BeforeDelete.Handler.class)) {
                handlers.add((BeforeDelete.Handler) handler);
            }

            return handlers;
        }

        public List<AfterDelete.Handler> afterDeleteHandlers() {
            List<AfterDelete.Handler> handlers = new List<AfterDelete.Handler>();

            for (Object handler : this.newHandlers(System.TriggerOperation.AFTER_DELETE, AfterDelete.Handler.class)) {
                handlers.add((AfterDelete.Handler) handler);
            }

            return handlers;
        }

        public List<AfterUndelete.Handler> afterUndeleteHandlers() {
            List<AfterUndelete.Handler> handlers = new List<AfterUndelete.Handler>();

            for (Object handler : this.newHandlers(System.TriggerOperation.AFTER_UNDELETE, AfterUndelete.Handler.class)) {
                handlers.add((AfterUndelete.Handler) handler);
            }

            return handlers;
        }

        private List<Object> newHandlers(System.TriggerOperation triggerOperation, System.Type handlerInterface) {
            List<Object> handlers = new List<Object>();

            for (TriggerHandler__mdt handlerRow : TriggerOrchestrator.metadataBypass.getHandlerRows(this.sObjectType, triggerOperation)) {
                if (!TriggerOrchestrator.metadataBypass.isHandlerBypassed(handlerRow)) {
                    handlers.add(this.newHandler(handlerRow.ApexClassName__c.trim(), handlerInterface));
                }
            }

            return handlers;
        }

        private Object newHandler(String className, System.Type handlerInterface) {
            System.Type handlerType = Type.forName(className) ?? Type.forName(null, className);

            if (handlerType == null) {
                throw new TriggerTypes.TriggerLibException('Handler class ' + className + ' was not found.');
            }

            if (!handlerInterface.isAssignableFrom(handlerType)) {
                throw new TriggerTypes.TriggerLibException('Handler class ' + className + ' does not implement ' + handlerInterface.getName() + '.');
            }

            try {
                return handlerType.newInstance();
            } catch (Exception e) {
                throw new TriggerTypes.TriggerLibException('Handler class ' + className + ' could not be instantiated.', e);
            }
        }
    }

    private class TriggerStack {
        private List<Operation> executionStack = new List<Operation>();

        public void push(Operation operation) {
            this.executionStack.add(operation);
        }

        public void popLast() {
            this.executionStack.remove(this.executionStack.size() - 1);
        }

        public Boolean isMainTransactionChunkCompleted() {
            return this.executionStack.isEmpty();
        }
    }

    @TestVisible
    private class TriggerLogger {
        @TestVisible
        private Logger logger = this.resolveLogger();

        public void log(Error error) {
            this.logger?.log(error);
        }

        public void flush() {
            this.logger?.flush();
        }

        private Logger resolveLogger() {
            List<ApexTypeImplementor> implementors = SOQL.of('ApexTypeImplementor')
                .with(ApexTypeImplementor.ClassName, ApexTypeImplementor.ClassNamespacePrefix)
                .whereAre(SOQL.Filter.with(ApexTypeImplementor.InterfaceName).equal('TriggerOrchestrator.Logger'))
                .whereAre(SOQL.Filter.with(ApexTypeImplementor.InterfaceNamespacePrefix).equal(TriggerOrchestrator.class.getName().substringBetween('', '.')))
                .whereAre(SOQL.Filter.with(ApexTypeImplementor.IsConcrete).isTrue())
                .systemMode()
                .setLimit(2)
                .mockId('ApexTypeImplementor')
                .toList();

            if (implementors.size() > 1) {
                throw new TriggerTypes.TriggerLibException('Multiple implementations of TriggerOrchestrator.Logger found. Only one implementation is allowed.');
            }

            if (implementors.isEmpty()) {
                return null;
            }

            return (Logger) Type.forName(implementors[0].ClassNamespacePrefix, implementors[0].ClassName)?.newInstance();
        }
    }

    private class TriggerError implements Error {
        public String handlerName;
        public SObjectType sObjectType;
        public System.Exception thrownException;
        public System.TriggerOperation triggerOperation;
        public Set<Id> recordIds = new Set<Id>();

        public String getHandlerName() {
            return this.handlerName;
        }

        public SObjectType getSObjectType() {
            return this.sObjectType;
        }

        public Exception getException() {
            return this.thrownException;
        }

        public System.TriggerOperation getOperation() {
            return this.triggerOperation;
        }

        public Set<Id> getRecordIds() {
            return this.recordIds;
        }

        public TriggerError withException(System.Exception thrownException) {
            this.thrownException = thrownException;
            return this;
        }

        public TriggerError withHandlerName(String handlerName) {
            this.handlerName = handlerName;
            return this;
        }

        public TriggerError withContext(TriggerContext context) {
            this.sObjectType = context.sObjectType;
            this.triggerOperation = context.triggerOperation;
            return this;
        }

        public TriggerError withRecords(List<TriggerTypes.TriggerRecord> records) {
            for (TriggerTypes.TriggerRecord record : records) {
                if (record.getId() != null) {
                    this.recordIds.add(record.getId());
                }
            }
            return this;
        }
    }

    public abstract class Operation {
        public void execute(TriggerOrchestrator orchestrator) {
            List<HandlerExecutor> activeExecutors = this.getActiveExecutors(orchestrator);

            if (activeExecutors.isEmpty()) {
                return;
            }

            orchestrator.parentLoader.collectDeclarations(activeExecutors);

            for (HandlerExecutor executor : activeExecutors) {
                executor.execute(orchestrator.context.triggerRecords);
            }

            orchestrator.sharedUnitOfWork.commitWork();
        }

        private List<HandlerExecutor> getActiveExecutors(TriggerOrchestrator orchestrator) {
            List<HandlerExecutor> activeExecutors = new List<HandlerExecutor>();

            for (HandlerExecutor executor : this.buildExecutors(orchestrator)) {
                if (!executor.isBypassed()) {
                    activeExecutors.add(executor);
                }
            }

            return activeExecutors;
        }

        protected abstract List<HandlerExecutor> buildExecutors(TriggerOrchestrator orchestrator);
    }

    public abstract class HandlerExecutor {
        protected String handlerName;

        protected TriggerOrchestrator orchestrator;
        protected ParentDeclaration parentDeclaration;
        protected RelatedLoader relatedLoader;
        protected HandlerHooks handlerHooks;

        protected List<TriggerTypes.TriggerRecord> qualifiedRecords = new List<TriggerTypes.TriggerRecord>();

        public HandlerExecutor(Object handler, TriggerOrchestrator orchestrator) {
            this.handlerName = handler.toString().substringBefore(':');
            this.orchestrator = orchestrator;
        }

        public Boolean isBypassed() {
            return this.isBypassedByApexOrMetadata() || this.handlerHooks.isBypassedByAddOn();
        }

        private Boolean isBypassedByApexOrMetadata() {
            return TriggerOrchestrator.triggerBypass.isHandlerBypassed(this.handlerName) ||
                TriggerOrchestrator.metadataBypass.isHandlerBypassed(this.orchestrator.context, this.handlerName);
        }

        public abstract void execute(List<TriggerTypes.TriggerRecord> records);

        protected void handleException(Exception e) {
            this.logError(e);

            if (e instanceof TriggerTypes.TriggerLibException || e instanceof EventBus.RetryableException || !this.handlerHooks.continuesOnError()) {
                throw e;
            }
        }

        protected void logError(Exception e) {
            this.logError(e, this.orchestrator.context.triggerRecords);
        }

        protected void logError(Exception e, TriggerTypes.TriggerRecord record) {
            this.logError(e, new List<TriggerTypes.TriggerRecord>{ record });
        }

        private void logError(Exception e, List<TriggerTypes.TriggerRecord> records) {
            TriggerOrchestrator.triggerLogger.log(
                new TriggerError().withException(e).withHandlerName(this.handlerName).withContext(this.orchestrator.context).withRecords(records)
            );
        }

        protected Integer getUndeclaredQueries() {
            return Limits.getQueries() - this.orchestrator.parentLoader.queries - this.relatedLoader.queries;
        }
    }

    public abstract class ParentDeclaration {
        public virtual Map<SObjectField, TriggerTypes.ParentFields> getNewParentFields() {
            return new Map<SObjectField, TriggerTypes.ParentFields>();
        }

        public virtual Map<SObjectField, TriggerTypes.ParentFields> getOldParentFields() {
            return new Map<SObjectField, TriggerTypes.ParentFields>();
        }
    }

    public class ParentLoader implements TriggerTypes.ParentLoader {
        public Integer queries = 0;

        private Set<SObjectField> lookupsForNewParents = new Set<SObjectField>();
        private Set<SObjectField> lookupsForOldParents = new Set<SObjectField>();
        private Set<SObjectField> loadedLookups = new Set<SObjectField>();

        private Map<String, SObjectField> lookupByRelationshipName = new Map<String, SObjectField>();
        private Map<SObjectField, Set<String>> fieldPathsByLookup = new Map<SObjectField, Set<String>>();
        private Map<SObjectField, Map<Id, SObject>> cachedParentsByLookup = new Map<SObjectField, Map<Id, SObject>>();
        private Map<SObjectField, Map<SObjectType, Set<String>>> fieldPathsByParentTypeByLookup = new Map<SObjectField, Map<SObjectType, Set<String>>>();

        private Boolean areSavedRecordsQueried = false;

        private TriggerContext context;

        public ParentLoader(TriggerContext context) {
            this.context = context;
        }

        public void collectDeclarations(List<HandlerExecutor> handlers) {
            for (HandlerExecutor handler : handlers) {
                this.declareNewParents(handler.parentDeclaration.getNewParentFields());
                this.declareOldParents(handler.parentDeclaration.getOldParentFields());
            }

            for (TriggerTypes.TriggerRecord record : this.context.triggerRecords) {
                record.setParentLoader(this);
            }
        }

        public void load(String relationshipName) {
            SObjectField lookupField = this.lookupByRelationshipName.get(relationshipName);

            if (lookupField == null || this.loadedLookups.contains(lookupField)) {
                return;
            }

            Integer queriesBefore = Limits.getQueries();

            this.queryParentsInOneRelationshipQuery(lookupField);
            this.queryParentsNotQueriedYet(lookupField);
            this.attachParentsToTriggerRecords(lookupField);

            this.loadedLookups.add(lookupField);

            this.queries += Limits.getQueries() - queriesBefore;
        }

        public void refreshNewParents(List<TriggerTypes.TriggerRecord> records) {
            if (records.isEmpty()) {
                return;
            }

            for (SObjectField lookupField : this.loadedLookups) {
                this.queryParents(lookupField, this.notQueriedNewParentIds(lookupField, records));
                this.attachNewParents(lookupField, records);
            }
        }

        public void refreshRegisteredParent(SObject registeredRecord) {
            for (Map<Id, SObject> cachedParentById : this.cachedParentsByLookup.values()) {
                SObject cachedParent = cachedParentById.get(registeredRecord.Id);

                if (cachedParent != null) {
                    this.copyLoadedFields(registeredRecord, cachedParent);
                }
            }
        }

        private void copyLoadedFields(SObject registeredRecord, SObject cachedParent) {
            Map<String, Object> loadedValueByField = cachedParent.getPopulatedFieldsAsMap();
            Map<String, Object> registeredValueByField = registeredRecord.getPopulatedFieldsAsMap();

            for (String field : registeredValueByField.keySet()) {
                if (loadedValueByField.containsKey(field)) {
                    cachedParent.put(field, registeredValueByField.get(field));
                }
            }
        }

        private void declareNewParents(Map<SObjectField, TriggerTypes.ParentFields> parentFieldsByLookup) {
            this.lookupsForNewParents.addAll(parentFieldsByLookup.keySet());
            this.declare(parentFieldsByLookup);
        }

        private void declareOldParents(Map<SObjectField, TriggerTypes.ParentFields> parentFieldsByLookup) {
            this.lookupsForOldParents.addAll(parentFieldsByLookup.keySet());
            this.declare(parentFieldsByLookup);
        }

        private void declare(Map<SObjectField, TriggerTypes.ParentFields> parentFieldsByLookup) {
            for (SObjectField lookupField : parentFieldsByLookup.keySet()) {
                if (!this.fieldPathsByLookup.containsKey(lookupField)) {
                    this.fieldPathsByLookup.put(lookupField, new Set<String>());
                }
                if (!this.cachedParentsByLookup.containsKey(lookupField)) {
                    this.cachedParentsByLookup.put(lookupField, new Map<Id, SObject>());
                }

                this.lookupByRelationshipName.put(lookupField.getDescribe().getRelationshipName(), lookupField);
                this.declareFields(lookupField, parentFieldsByLookup.get(lookupField));
            }
        }

        private void declareFields(SObjectField lookupField, TriggerTypes.ParentFields parentFields) {
            if (this.isPolymorphic(lookupField)) {
                this.requireWhenType(lookupField, parentFields);
                this.declarePolymorphicFields(lookupField, parentFields);
                return;
            }

            this.rejectWhenType(lookupField, parentFields);
            this.declarePlainFields(lookupField, parentFields);
        }

        private Boolean isPolymorphic(SObjectField lookupField) {
            return lookupField.getDescribe().getReferenceTo().size() > 1;
        }

        private void requireWhenType(SObjectField lookupField, TriggerTypes.ParentFields parentFields) {
            if (!parentFields.getFields().isEmpty() || parentFields.getPolymorphicFields().isEmpty()) {
                throw new TriggerTypes.TriggerLibException(
                    this.context.sObjectType + '.' + lookupField + ' is a polymorphic lookup. Name the parent object before its fields with ParentFields.whenType(SObjectType).'
                );
            }
        }

        private void declarePolymorphicFields(SObjectField lookupField, TriggerTypes.ParentFields parentFields) {
            if (!this.fieldPathsByParentTypeByLookup.containsKey(lookupField)) {
                this.fieldPathsByParentTypeByLookup.put(lookupField, new Map<SObjectType, Set<String>>());
            }

            Map<SObjectType, Set<String>> fieldPathsByParentType = this.fieldPathsByParentTypeByLookup.get(lookupField);
            Map<SObjectType, List<String>> fieldsByType = parentFields.getPolymorphicFields();

            for (SObjectType parentType : fieldsByType.keySet()) {
                if (!fieldPathsByParentType.containsKey(parentType)) {
                    fieldPathsByParentType.put(parentType, new Set<String>());
                }

                fieldPathsByParentType.get(parentType).addAll(fieldsByType.get(parentType));
            }
        }

        private void rejectWhenType(SObjectField lookupField, TriggerTypes.ParentFields parentFields) {
            if (!parentFields.getPolymorphicFields().isEmpty()) {
                throw new TriggerTypes.TriggerLibException(
                    this.context.sObjectType + '.' + lookupField + ' is not a polymorphic lookup. Declare its fields without ParentFields.whenType(SObjectType).'
                );
            }
        }

        private void declarePlainFields(SObjectField lookupField, TriggerTypes.ParentFields parentFields) {
            this.fieldPathsByLookup.get(lookupField).addAll(parentFields.getFields());
        }

        private void queryParentsInOneRelationshipQuery(SObjectField requestedLookupField) {
            if (!this.lookupsForNewParents.contains(requestedLookupField) || this.fieldPathsByParentTypeByLookup.containsKey(requestedLookupField)) {
                return;
            }

            if (this.areSavedRecordsQueried || this.cannotQueryNewLookupValues()) {
                return;
            }

            Set<SObjectField> lookupsReadFromSavedRecords = this.nonPolymorphicLookupsForNewParents();

            Set<String> fieldsToQuery = new Set<String>();

            for (SObjectField lookupField : lookupsReadFromSavedRecords) {
                fieldsToQuery.addAll(this.getFieldPathsForLookup(lookupField));
            }

            List<SObject> savedRecords = SOQL.of(this.context.sObjectType)
                .with(fieldsToQuery)
                .byIds(this.context.newRecords)
                .systemMode()
                .withoutSharing()
                .mockId('savedTriggerRecords')
                .toList();

            for (SObjectField lookupField : lookupsReadFromSavedRecords) {
                Map<Id, SObject> cachedParentById = this.cachedParentsByLookup.get(lookupField);
                String relationshipName = lookupField.getDescribe().getRelationshipName();

                for (SObject savedRecord : savedRecords) {
                    SObject parent = savedRecord.getSObject(relationshipName);

                    if (parent != null) {
                        cachedParentById.put(parent.Id, parent);
                    }
                }
            }

            this.areSavedRecordsQueried = true;
        }

        private Boolean cannotQueryNewLookupValues() {
            return new List<System.TriggerOperation>{
                    System.TriggerOperation.BEFORE_INSERT,
                    System.TriggerOperation.BEFORE_UPDATE,
                    System.TriggerOperation.BEFORE_DELETE,
                    System.TriggerOperation.AFTER_DELETE
                }
                .contains(this.context.triggerOperation);
        }

        private Set<SObjectField> nonPolymorphicLookupsForNewParents() {
            Set<SObjectField> nonPolymorphicLookups = new Set<SObjectField>(this.lookupsForNewParents);
            nonPolymorphicLookups.removeAll(this.fieldPathsByParentTypeByLookup.keySet());

            return nonPolymorphicLookups;
        }

        private Set<String> getFieldPathsForLookup(SObjectField lookupField) {
            String relationshipName = lookupField.getDescribe().getRelationshipName();
            Set<String> fieldPaths = new Set<String>{ relationshipName + '.Id' };

            for (String field : this.fieldPathsByLookup.get(lookupField)) {
                fieldPaths.add(relationshipName + '.' + field);
            }

            return fieldPaths;
        }

        private void queryParentsNotQueriedYet(SObjectField lookupField) {
            Set<Id> parentIdsToQuery = new Set<Id>();

            parentIdsToQuery.addAll(this.notQueriedNewParentIds(lookupField, this.context.triggerRecords));
            parentIdsToQuery.addAll(this.notQueriedOldParentIds(lookupField, this.context.triggerRecords));

            this.queryParents(lookupField, parentIdsToQuery);
        }

        private Set<Id> notQueriedNewParentIds(SObjectField lookupField, List<TriggerTypes.TriggerRecord> records) {
            Set<Id> parentIds = new Set<Id>();

            if (!this.lookupsForNewParents.contains(lookupField)) {
                return parentIds;
            }

            Map<Id, SObject> cachedParentById = this.cachedParentsByLookup.get(lookupField);

            for (TriggerTypes.TriggerRecord record : records) {
                Id parentId = record.getNewParentId(lookupField);

                if (parentId != null && !cachedParentById.containsKey(parentId)) {
                    parentIds.add(parentId);
                }
            }

            return parentIds;
        }

        private Set<Id> notQueriedOldParentIds(SObjectField lookupField, List<TriggerTypes.TriggerRecord> records) {
            Set<Id> parentIds = new Set<Id>();

            if (!this.lookupsForOldParents.contains(lookupField)) {
                return parentIds;
            }

            Map<Id, SObject> cachedParentById = this.cachedParentsByLookup.get(lookupField);

            for (TriggerTypes.TriggerRecord record : records) {
                Id parentId = record.getOldParentId(lookupField);

                if (parentId != null && !cachedParentById.containsKey(parentId)) {
                    parentIds.add(parentId);
                }
            }

            return parentIds;
        }

        private void queryParents(SObjectField lookupField, Set<Id> parentIdsToQuery) {
            if (parentIdsToQuery.isEmpty()) {
                return;
            }

            if (this.fieldPathsByParentTypeByLookup.containsKey(lookupField)) {
                this.queryParentsByType(lookupField, parentIdsToQuery);
                return;
            }

            Map<Id, SObject> queriedParentById = SOQL.of(lookupField.getDescribe().getReferenceTo()[0])
                .with(this.fieldPathsByLookup.get(lookupField))
                .byIds(parentIdsToQuery)
                .systemMode()
                .withoutSharing()
                .toMap();

            Map<Id, SObject> cachedParentById = this.cachedParentsByLookup.get(lookupField);

            for (Id parentId : parentIdsToQuery) {
                cachedParentById.put(parentId, queriedParentById.get(parentId));
            }
        }

        private void queryParentsByType(SObjectField lookupField, Set<Id> parentIdsToQuery) {
            Map<SObjectType, Set<Id>> parentIdsByType = new Map<SObjectType, Set<Id>>();

            for (Id parentId : parentIdsToQuery) {
                if (!parentIdsByType.containsKey(parentId.getSObjectType())) {
                    parentIdsByType.put(parentId.getSObjectType(), new Set<Id>());
                }

                parentIdsByType.get(parentId.getSObjectType()).add(parentId);
            }

            Map<SObjectType, Set<String>> fieldPathsByParentType = this.fieldPathsByParentTypeByLookup.get(lookupField);
            Map<Id, SObject> queriedParentById = new Map<Id, SObject>();

            for (SObjectType parentType : fieldPathsByParentType.keySet()) {
                if (parentIdsByType.containsKey(parentType)) {
                    queriedParentById.putAll(
                        SOQL.of(parentType).with(fieldPathsByParentType.get(parentType)).byIds(parentIdsByType.get(parentType)).systemMode().withoutSharing().toMap()
                    );
                }
            }

            Map<Id, SObject> cachedParentById = this.cachedParentsByLookup.get(lookupField);

            for (Id parentId : parentIdsToQuery) {
                cachedParentById.put(parentId, queriedParentById.get(parentId));
            }
        }

        private void attachParentsToTriggerRecords(SObjectField lookupField) {
            this.attachNewParents(lookupField, this.context.triggerRecords);
            this.attachOldParents(lookupField, this.context.triggerRecords);
        }

        private void attachNewParents(SObjectField lookupField, List<TriggerTypes.TriggerRecord> records) {
            if (!this.lookupsForNewParents.contains(lookupField)) {
                return;
            }

            Map<Id, SObject> parentsById = this.cachedParentsByLookup.get(lookupField);
            String relationshipName = lookupField.getDescribe().getRelationshipName();

            for (TriggerTypes.TriggerRecord record : records) {
                record.setNewParent(relationshipName, parentsById.get(record.getNewParentId(lookupField)));
            }
        }

        private void attachOldParents(SObjectField lookupField, List<TriggerTypes.TriggerRecord> records) {
            if (!this.lookupsForOldParents.contains(lookupField)) {
                return;
            }

            Map<Id, SObject> parentsById = this.cachedParentsByLookup.get(lookupField);
            String relationshipName = lookupField.getDescribe().getRelationshipName();

            for (TriggerTypes.TriggerRecord record : records) {
                record.setOldParent(relationshipName, parentsById.get(record.getOldParentId(lookupField)));
            }
        }
    }

    public abstract class RelatedLoader implements TriggerTypes.RelatedLoader {
        public Integer queries = 0;

        protected List<TriggerTypes.TriggerRecord> records = new List<TriggerTypes.TriggerRecord>();

        private Map<String, TriggerTypes.RelatedRecords> relatedByProviderName = new Map<String, TriggerTypes.RelatedRecords>();

        public void attachTo(List<TriggerTypes.TriggerRecord> records) {
            this.records = records;

            for (TriggerTypes.TriggerRecord record : records) {
                record.setRelated(this.relatedByProviderName);
                record.setRelatedLoader(this);
            }
        }

        public void load(String providerName) {
            if (this.relatedByProviderName.containsKey(providerName)) {
                return;
            }

            Integer queriesBefore = Limits.getQueries();

            TriggerTypes.RelatedRecords related = this.queryRelated(providerName);

            this.queries += Limits.getQueries() - queriesBefore;

            if (related != null) {
                this.relatedByProviderName.put(providerName, related);
            }
        }

        protected List<SObject> mockedRowsOf(String providerName) {
            return TriggerOrchestrator.triggerMock.runningContext?.relatedRecordByProviderName.get(providerName);
        }

        protected abstract TriggerTypes.RelatedRecords queryRelated(String providerName);
    }

    public abstract class UnitOfWorkResolver {
        public abstract UnitOfWork resolve(UnitOfWork sharedUnitOfWork);
    }

    public class UnitOfWork implements TriggerTypes.UnitOfWork {
        private DML.Committable dml;
        private ParentLoader parentLoader;

        public UnitOfWork() {
            this(new DML().combineOnDuplicate().systemMode().withoutSharing().identifier('triggerUow'));
        }

        public UnitOfWork(DML.Committable dml) {
            this.dml = dml;
        }

        public UnitOfWork(ParentLoader parentLoader) {
            this();
            this.parentLoader = parentLoader;
        }

        public TriggerTypes.UnitOfWork toInsert(SObject record) {
            this.dml.toInsert(record);
            return this;
        }

        public TriggerTypes.UnitOfWork toInsert(DML.Record record) {
            this.dml.toInsert(record);
            return this;
        }

        public TriggerTypes.UnitOfWork toUpdate(SObject record) {
            this.dml.toUpdate(record);
            this.parentLoader?.refreshRegisteredParent(record);
            return this;
        }

        public TriggerTypes.UnitOfWork toUpdate(DML.Record record) {
            this.dml.toUpdate(record);
            return this;
        }

        public TriggerTypes.UnitOfWork toUpsert(SObject record, SObjectField externalIdField) {
            this.dml.toUpsert(record, externalIdField);
            return this;
        }

        public TriggerTypes.UnitOfWork toDelete(SObject record) {
            this.dml.toDelete(record);
            return this;
        }

        public TriggerTypes.UnitOfWork toPublish(SObject event) {
            this.dml.toPublish(event);
            return this;
        }

        public void commitWork() {
            this.dml.commitWork();
        }
    }

    public abstract class HandlerHooks {
        public abstract Boolean isBypassedByAddOn();
        public abstract void finalize(List<TriggerTypes.TriggerRecord> qualifiedRecords);
        public abstract Boolean continuesOnError();
    }

    public class FeatureManagement {
        private Map<String, Boolean> hasPermissionByUserIdAndPermissionName = new Map<String, Boolean>();

        public Boolean checkPermission(String permissionApiName) {
            String userIdAndPermissionName = UserInfo.getUserId() + ':' + permissionApiName.toLowerCase();

            if (!this.hasPermissionByUserIdAndPermissionName.containsKey(userIdAndPermissionName)) {
                this.hasPermissionByUserIdAndPermissionName.put(userIdAndPermissionName, System.FeatureManagement.checkPermission(permissionApiName));
            }

            return this.hasPermissionByUserIdAndPermissionName.get(userIdAndPermissionName);
        }
    }

    public abstract class RecursionTracker {
        public Integer maxRunsPerRecord = 3;
        private Map<Id, Integer> runCountByRecordId;

        public RecursionTracker(String recursionScope) {
            TriggerOrchestrator.runCounter.registerScope(recursionScope);
            this.runCountByRecordId = TriggerOrchestrator.runCounter.getForRecursionScope(recursionScope);
        }

        public Boolean isDepthReached(TriggerTypes.TriggerRecord record) {
            return (this.runCountByRecordId.get(record.getId()) ?? 0) >= this.maxRunsPerRecord;
        }

        public Boolean isSkippedByRecursionGuard(TriggerTypes.TriggerRecord record) {
            return this.isDepthReached(record) && this.hasRecursionGuard();
        }

        public void countRun(TriggerTypes.TriggerRecord record) {
            Id recordId = record.getId();

            this.runCountByRecordId.put(recordId, (this.runCountByRecordId.get(recordId) ?? 0) + 1);
        }

        public abstract Boolean hasRecursionGuard();
    }

    private class RunCounter {
        private Map<String, Map<Id, Integer>> runCountByRecordIdByScope = new Map<String, Map<Id, Integer>>();

        public void registerScope(String recursionScope) {
            if (!this.runCountByRecordIdByScope.containsKey(recursionScope)) {
                this.runCountByRecordIdByScope.put(recursionScope, new Map<Id, Integer>());
            }
        }

        public Map<Id, Integer> getForRecursionScope(String recursionScope) {
            return this.runCountByRecordIdByScope.get(recursionScope);
        }
    }

    private class TriggerMock implements Mockable {
        private Map<String, List<MockedContext>> mockedContextsByClassName = new Map<String, List<MockedContext>>();
        private MockedContext runningContext;

        public BeforeInsertMockable beforeInsertFor(System.Type handlerOrOrchestratorType) {
            BeforeInsert.MockedContext mockedContext = new BeforeInsert.MockedContext();
            this.addMockedContext(handlerOrOrchestratorType, mockedContext);
            return mockedContext;
        }

        public AfterInsertMockable afterInsertFor(System.Type handlerOrOrchestratorType) {
            AfterInsert.MockedContext mockedContext = new AfterInsert.MockedContext();
            this.addMockedContext(handlerOrOrchestratorType, mockedContext);
            return mockedContext;
        }

        public BeforeUpdateMockable beforeUpdateFor(System.Type handlerOrOrchestratorType) {
            BeforeUpdate.MockedContext mockedContext = new BeforeUpdate.MockedContext();
            this.addMockedContext(handlerOrOrchestratorType, mockedContext);
            return mockedContext;
        }

        public AfterUpdateMockable afterUpdateFor(System.Type handlerOrOrchestratorType) {
            AfterUpdate.MockedContext mockedContext = new AfterUpdate.MockedContext();
            this.addMockedContext(handlerOrOrchestratorType, mockedContext);
            return mockedContext;
        }

        public BeforeDeleteMockable beforeDeleteFor(System.Type handlerOrOrchestratorType) {
            BeforeDelete.MockedContext mockedContext = new BeforeDelete.MockedContext();
            this.addMockedContext(handlerOrOrchestratorType, mockedContext);
            return mockedContext;
        }

        public AfterDeleteMockable afterDeleteFor(System.Type handlerOrOrchestratorType) {
            AfterDelete.MockedContext mockedContext = new AfterDelete.MockedContext();
            this.addMockedContext(handlerOrOrchestratorType, mockedContext);
            return mockedContext;
        }

        public AfterUndeleteMockable afterUndeleteFor(System.Type handlerOrOrchestratorType) {
            AfterUndelete.MockedContext mockedContext = new AfterUndelete.MockedContext();
            this.addMockedContext(handlerOrOrchestratorType, mockedContext);
            return mockedContext;
        }

        public Mockable permission(String permissionName) {
            TriggerOrchestrator.featureManagement.hasPermissionByUserIdAndPermissionName.put(UserInfo.getUserId() + ':' + permissionName.toLowerCase(), true);
            return this;
        }

        public Results retrieveResultsFor(System.Type handlerOrOrchestratorType) {
            String className = ('.' + handlerOrOrchestratorType.getName()).substringAfterLast('.');

            if (!this.mockedContextsByClassName.containsKey(className)) {
                throw new TriggerTypes.TriggerLibException('No trigger context is mocked for ' + className + '.');
            }

            return new MockedResults();
        }

        public MockedContext nextContextFor(Object handler) {
            String className = String.valueOf(handler).substringBefore(':');
            List<MockedContext> mockedContexts = this.mockedContextsByClassName.get(className);

            if (mockedContexts == null) {
                throw new TriggerTypes.TriggerLibException(
                    'No trigger context is mocked for ' + className + '. Call TriggerOrchestrator.mock() for this handler before running the test.'
                );
            }

            return mockedContexts.size() > 1 ? mockedContexts.remove(0) : mockedContexts[0];
        }

        private void addMockedContext(System.Type handlerOrOrchestratorType, MockedContext mockedContext) {
            String className = ('.' + handlerOrOrchestratorType.getName()).substringAfterLast('.');
            List<MockedContext> mockedContexts = this.mockedContextsByClassName.get(className) ?? new List<MockedContext>();

            mockedContexts.add(mockedContext);
            this.mockedContextsByClassName.put(className, mockedContexts);
        }
    }

    private class MockedResults implements Results {
        public DML.OperationResult insertsOf(SObjectType objectType) {
            return DML.retrieveResultFor('triggerUow').insertsOf(objectType);
        }

        public DML.OperationResult updatesOf(SObjectType objectType) {
            return DML.retrieveResultFor('triggerUow').updatesOf(objectType);
        }

        public DML.OperationResult upsertsOf(SObjectType objectType) {
            return DML.retrieveResultFor('triggerUow').upsertsOf(objectType);
        }

        public DML.OperationResult deletesOf(SObjectType objectType) {
            return DML.retrieveResultFor('triggerUow').deletesOf(objectType);
        }

        public DML.OperationResult undeletesOf(SObjectType objectType) {
            return DML.retrieveResultFor('triggerUow').undeletesOf(objectType);
        }

        public DML.OperationResult mergesOf(SObjectType objectType) {
            return DML.retrieveResultFor('triggerUow').mergesOf(objectType);
        }

        public DML.OperationResult eventsOf(SObjectType objectType) {
            return DML.retrieveResultFor('triggerUow').eventsOf(objectType);
        }
    }

    public abstract class MockedContext {
        protected System.TriggerOperation triggerOperation;

        protected List<SObject> newRecords = new List<SObject>();
        protected List<SObject> oldRecords = new List<SObject>();

        protected Map<SObjectType, List<SObject>> parentsByType = new Map<SObjectType, List<SObject>>();
        protected Map<String, List<SObject>> relatedRecordByProviderName = new Map<String, List<SObject>>();

        protected Object handler;

        public MockedContext(System.TriggerOperation triggerOperation) {
            this.triggerOperation = triggerOperation;
        }

        public void run(Object handler) {
            this.handler = handler;

            this.mockParentQueries();

            SOQL.mock('savedTriggerRecords').thenReturn(new List<SObject>());
            DML.mock('triggerUow').allDmls();

            TriggerOrchestrator orchestrator = new TriggerOrchestrator(this);
            
            orchestrator.context.triggerOperation = this.triggerOperation;
            orchestrator.context.newRecords = this.typed(this.newRecords);
            orchestrator.context.oldRecords = this.typed(this.oldRecords);

            TriggerOrchestrator.triggerMock.runningContext = this;

            try {
                orchestrator.run();
            } finally {
                TriggerOrchestrator.triggerMock.runningContext = null;
            }
        }

        private void mockParentQueries() {
            for (SObjectType parentType : this.parentsByType.keySet()) {
                SOQL.mock(parentType).thenReturn(this.typed(this.parentsByType.get(parentType)));
            }
        }

        protected void addParents(SObjectField lookupField, List<SObject> parents) {
            // A polymorphic lookup, such as Task.WhatId, can mix parent types in one call, so each parent is filed under its own type.
            for (SObject parent : parents) {
                SObjectType parentType = parent.getSObjectType();

                if (!this.parentsByType.containsKey(parentType)) {
                    this.parentsByType.put(parentType, new List<SObject>());
                }

                this.parentsByType.get(parentType).add(parent);
            }
        }

        protected void addRelated(String providerName, List<SObject> rows) {
            if (!this.relatedRecordByProviderName.containsKey(providerName)) {
                this.relatedRecordByProviderName.put(providerName, new List<SObject>());
            }

            this.relatedRecordByProviderName.get(providerName).addAll(rows);
        }

        protected List<SObject> assignIds(List<SObject> records) {
            if (records.isEmpty() || !records[0].getSObjectType().getDescribe().fields.getMap().containsKey('Id')) {
                return records;
            }

            for (SObject record : records) {
                record.put('Id', record.Id ?? TriggerTypes.RandomIdGenerator.get(record.getSObjectType()));
            }

            return records;
        }

        protected void shareIds(List<SObject> newRecords, List<SObject> oldRecords) {
            for (Integer i = 0; i < newRecords.size(); i++) {
                Id recordId = newRecords[i].Id ?? oldRecords[i].Id ?? TriggerTypes.RandomIdGenerator.get(newRecords[i].getSObjectType());

                newRecords[i].put('Id', recordId);
                oldRecords[i].put('Id', recordId);
            }
        }

        private List<SObject> typed(List<SObject> records) {
            if (records.isEmpty()) {
                return null;
            }

            List<SObject> typedRecords = (List<SObject>) Type.forName('List<Schema.' + String.valueOf(records[0].getSObjectType()) + '>').newInstance();
            typedRecords.addAll(records);

            return typedRecords;
        }
    }
}
