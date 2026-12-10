/**
 * Copyright (c) 2026 Beyond The Cloud Sp. z o.o. (BeyondTheCloud.Dev)
 * Licensed under the MIT License (https://github.com/beyond-the-cloud-dev/trigger-lib/blob/main/LICENSE)
 *
 * v1.1.0
 **/
public class AfterInsert {
    // Roles - pick one

    public interface Writer extends Handler {
        Boolean writeOnAfterInsertWhen(TriggerTypes.InsertRecord record);
        void writeOnAfterInsert(TriggerTypes.InsertRecord record, TriggerTypes.UnitOfWork unitOfWork);
    }

    public interface Dispatcher extends Handler {
        Boolean dispatchOnAfterInsertWhen(TriggerTypes.InsertRecord record);
        void dispatchOnAfterInsert(TriggerTypes.InsertRecords records);
    }

    // Add-ons - pick as many as you need

    public interface ParentQuery {
        Map<SObjectField, TriggerTypes.ParentFields> queryParentsOnAfterInsert();
    }

    public interface RelatedQuery {
        Map<String, AfterInsert.RecordsProvider> queryRelatedOnAfterInsert();
    }

    public interface RecordsProvider {
        List<SObject> query(TriggerTypes.InsertRecords records);
        String keyOf(SObject row);
    }

    public interface OwnUnitOfWork {
        DML.Committable ownUnitOfWorkOnAfterInsert();
    }

    public interface Bypassable {
        Boolean bypassOnAfterInsertWhen();
    }

    public interface Finalizer {
        void finalizeOnAfterInsert(TriggerTypes.InsertRecords records);
    }

    public interface ContinueOnError {
    }

    // Marker

    public interface Handler {
    }

    // Implementation

    public class Operation extends TriggerOrchestrator.Operation {
        public override List<TriggerOrchestrator.HandlerExecutor> buildExecutors(TriggerOrchestrator orchestrator) {
            List<TriggerOrchestrator.HandlerExecutor> executors = new List<TriggerOrchestrator.HandlerExecutor>();

            for (AfterInsert.Handler handler : ((TriggerOrchestrator.AfterInsert) orchestrator.orchestrator).afterInsertHandlers()) {
                if (handler instanceof AfterInsert.Writer) {
                    executors.add(new AfterInsert.WriterExecutor((AfterInsert.Writer) handler, orchestrator));
                } else if (handler instanceof AfterInsert.Dispatcher) {
                    executors.add(new AfterInsert.DispatcherExecutor((AfterInsert.Dispatcher) handler, orchestrator));
                }
            }

            return executors;
        }
    }

    public class WriterExecutor extends TriggerOrchestrator.HandlerExecutor {
        private AfterInsert.Writer writer;
        private TriggerOrchestrator.UnitOfWork unitOfWork;

        public WriterExecutor(AfterInsert.Writer writer, TriggerOrchestrator orchestrator) {
            super(writer, orchestrator);

            this.writer = writer;
            this.parentDeclaration = new AfterInsert.ParentDeclaration(this.writer);
            this.relatedLoader = new AfterInsert.RelatedLoader(this.writer);
            this.unitOfWork = new AfterInsert.UnitOfWorkResolver(this.writer).resolve(this.orchestrator.sharedUnitOfWork);
            this.handlerHooks = new AfterInsert.HandlerHooks(this.writer);
        }

        public override void execute(List<TriggerTypes.TriggerRecord> records) {
            try {
                this.relatedLoader.attachTo(records);

                Integer queriesBefore = this.getUndeclaredQueries();
                Integer dmlStatementsBefore = Limits.getDmlStatements();
                Integer immediateEventsBefore = Limits.getPublishImmediateDML();

                for (TriggerTypes.TriggerRecord record : records) {
                    this.write(record);
                }

                Integer queriesAfter = this.getUndeclaredQueries();
                Integer dmlStatementsAfter = Limits.getDmlStatements();
                Integer immediateEventsAfter = Limits.getPublishImmediateDML();

                if (dmlStatementsAfter > dmlStatementsBefore || immediateEventsAfter > immediateEventsBefore) {
                    throw new TriggerTypes.TriggerLibException(
                        this.handlerName + ' performed DML in writeOnAfterInsertWhen or writeOnAfterInsert. Register that work in the unit of work.'
                    );
                }

                if (queriesAfter > queriesBefore) {
                    throw new TriggerTypes.TriggerLibException(
                        this.handlerName + ' performed SOQL in writeOnAfterInsertWhen or writeOnAfterInsert. Move that query to a ParentQuery or a RelatedQuery.'
                    );
                }

                this.handlerHooks.finalize(this.qualifiedRecords);
                this.commitOwnUnitOfWork();
            } catch (Exception e) {
                this.handleException(e);
            }
        }

        private void write(TriggerTypes.TriggerRecord record) {
            if (this.writer.writeOnAfterInsertWhen(record)) {
                this.qualifiedRecords.add(record);
                this.writer.writeOnAfterInsert(record, this.unitOfWork);
            }
        }

        private void commitOwnUnitOfWork() {
            if (this.qualifiedRecords.isEmpty() || this.unitOfWork === this.orchestrator.sharedUnitOfWork) {
                return;
            }

            this.unitOfWork.commitWork();
        }
    }

    public class DispatcherExecutor extends TriggerOrchestrator.HandlerExecutor {
        private AfterInsert.Dispatcher dispatcher;

        public DispatcherExecutor(AfterInsert.Dispatcher dispatcher, TriggerOrchestrator orchestrator) {
            super(dispatcher, orchestrator);

            this.dispatcher = dispatcher;
            this.parentDeclaration = new AfterInsert.ParentDeclaration(this.dispatcher);
            this.relatedLoader = new AfterInsert.RelatedLoader(this.dispatcher);
            this.handlerHooks = new AfterInsert.HandlerHooks(this.dispatcher);
        }

        public override void execute(List<TriggerTypes.TriggerRecord> records) {
            try {
                this.relatedLoader.attachTo(records);

                Integer queriesBefore = this.getUndeclaredQueries();
                Integer dmlStatementsBefore = Limits.getDmlStatements();
                Integer immediateEventsBefore = Limits.getPublishImmediateDML();

                for (TriggerTypes.TriggerRecord record : records) {
                    this.qualify(record);
                }

                Integer queriesAfter = this.getUndeclaredQueries();
                Integer dmlStatementsAfter = Limits.getDmlStatements();
                Integer immediateEventsAfter = Limits.getPublishImmediateDML();

                if (dmlStatementsAfter > dmlStatementsBefore || immediateEventsAfter > immediateEventsBefore) {
                    throw new TriggerTypes.TriggerLibException(this.handlerName + ' performed DML in dispatchOnAfterInsertWhen. Move that work to an after insert Writer.');
                }

                if (queriesAfter > queriesBefore) {
                    throw new TriggerTypes.TriggerLibException(
                        this.handlerName + ' performed SOQL in dispatchOnAfterInsertWhen. Move that query to a ParentQuery or a RelatedQuery.'
                    );
                }

                this.dispatch();
                this.handlerHooks.finalize(this.qualifiedRecords);
            } catch (Exception e) {
                this.handleException(e);
            }
        }

        private void qualify(TriggerTypes.TriggerRecord record) {
            if (this.dispatcher.dispatchOnAfterInsertWhen(record)) {
                this.qualifiedRecords.add(record);
            }
        }

        private void dispatch() {
            if (this.qualifiedRecords.isEmpty()) {
                return;
            }

            this.dispatcher.dispatchOnAfterInsert(new TriggerTypes.InsertTriggerRecords(this.qualifiedRecords));
        }
    }

    public class ParentDeclaration extends TriggerOrchestrator.ParentDeclaration {
        private AfterInsert.Handler handler;

        public ParentDeclaration(AfterInsert.Handler handler) {
            this.handler = handler;
        }

        public override Map<SObjectField, TriggerTypes.ParentFields> getNewParentFields() {
            if (this.handler instanceof AfterInsert.ParentQuery) {
                return ((AfterInsert.ParentQuery) this.handler).queryParentsOnAfterInsert();
            }

            return new Map<SObjectField, TriggerTypes.ParentFields>();
        }
    }

    public class RelatedLoader extends TriggerOrchestrator.RelatedLoader {
        private AfterInsert.Handler handler;
        private Map<String, AfterInsert.RecordsProvider> providers;

        public RelatedLoader(AfterInsert.Handler handler) {
            this.handler = handler;
        }

        public override TriggerTypes.RelatedRecords queryRelated(String providerName) {
            if (!(this.handler instanceof AfterInsert.RelatedQuery)) {
                return null;
            }

            if (this.providers == null) {
                this.providers = ((AfterInsert.RelatedQuery) this.handler).queryRelatedOnAfterInsert() ?? new Map<String, AfterInsert.RecordsProvider>();
            }

            AfterInsert.RecordsProvider provider = this.providers.get(providerName);

            if (provider == null) {
                return null;
            }

            TriggerTypes.InsertRecords insertRecords = new TriggerTypes.InsertTriggerRecords(this.records);
            TriggerTypes.ProvidedRecords related = new TriggerTypes.ProvidedRecords(this.mockedRowsOf(providerName) ?? provider.query(insertRecords));

            for (SObject row : related.getRecords()) {
                related.groupUnderKey(provider.keyOf(row), row);
            }

            return related;
        }
    }

    public class UnitOfWorkResolver extends TriggerOrchestrator.UnitOfWorkResolver {
        private AfterInsert.Writer writer;

        public UnitOfWorkResolver(AfterInsert.Writer writer) {
            this.writer = writer;
        }

        public override TriggerOrchestrator.UnitOfWork resolve(TriggerOrchestrator.UnitOfWork sharedUnitOfWork) {
            if (this.writer instanceof AfterInsert.OwnUnitOfWork) {
                return new TriggerOrchestrator.UnitOfWork(((AfterInsert.OwnUnitOfWork) this.writer).ownUnitOfWorkOnAfterInsert());
            }

            if (this.writer instanceof AfterInsert.ContinueOnError) {
                return new TriggerOrchestrator.UnitOfWork();
            }

            return sharedUnitOfWork;
        }
    }

    public class HandlerHooks extends TriggerOrchestrator.HandlerHooks {
        private AfterInsert.Handler handler;

        public HandlerHooks(AfterInsert.Handler handler) {
            this.handler = handler;
        }

        public override Boolean isBypassedByAddOn() {
            return (this.handler instanceof AfterInsert.Bypassable && ((AfterInsert.Bypassable) this.handler).bypassOnAfterInsertWhen());
        }

        public override void finalize(List<TriggerTypes.TriggerRecord> qualifiedRecords) {
            if (qualifiedRecords.isEmpty() || !(this.handler instanceof AfterInsert.Finalizer)) {
                return;
            }

            ((AfterInsert.Finalizer) this.handler).finalizeOnAfterInsert(new TriggerTypes.InsertTriggerRecords(qualifiedRecords));
        }

        public override Boolean continuesOnError() {
            return this.handler instanceof AfterInsert.ContinueOnError;
        }
    }

    public class MockedContext extends TriggerOrchestrator.MockedContext implements TriggerOrchestrator.AfterInsertMockable, TriggerOrchestrator.AfterInsert {
        public MockedContext() {
            super(System.TriggerOperation.AFTER_INSERT);
        }

        public TriggerOrchestrator.AfterInsertMockable with(SObject row) {
            return this.with(new List<SObject>{ row });
        }

        public TriggerOrchestrator.AfterInsertMockable with(List<SObject> rows) {
            this.newRecords.addAll(this.assignIds(rows));

            return this;
        }

        public TriggerOrchestrator.AfterInsertMockable withParent(SObjectField lookupField, SObject parent) {
            return this.withParent(lookupField, new List<SObject>{ parent });
        }

        public TriggerOrchestrator.AfterInsertMockable withParent(SObjectField lookupField, List<SObject> parents) {
            this.addParents(lookupField, parents);
            return this;
        }

        public TriggerOrchestrator.AfterInsertMockable withRelated(String providerName, SObject row) {
            return this.withRelated(providerName, new List<SObject>{ row });
        }

        public TriggerOrchestrator.AfterInsertMockable withRelated(String providerName, List<SObject> rows) {
            this.addRelated(providerName, rows);
            return this;
        }

        public List<AfterInsert.Handler> afterInsertHandlers() {
            if (this.handler instanceof TriggerOrchestrator.AfterInsert) {
                return ((TriggerOrchestrator.AfterInsert) this.handler).afterInsertHandlers();
            }

            return new List<AfterInsert.Handler>{ (AfterInsert.Handler) this.handler };
        }
    }
}
