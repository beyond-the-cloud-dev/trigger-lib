/**
 * Copyright (c) 2026 Beyond The Cloud Sp. z o.o. (BeyondTheCloud.Dev)
 * Licensed under the MIT License (https://github.com/beyond-the-cloud-dev/trigger-lib/blob/main/LICENSE)
 *
 * v1.1.0
 **/
global class AfterUndelete {
    // Roles - pick one

    global interface Writer extends Handler {
        Boolean writeOnAfterUndeleteWhen(TriggerTypes.UndeleteRecord record);
        void writeOnAfterUndelete(TriggerTypes.UndeleteRecord record, TriggerTypes.UnitOfWork unitOfWork);
    }

    global interface Dispatcher extends Handler {
        Boolean dispatchOnAfterUndeleteWhen(TriggerTypes.UndeleteRecord record);
        void dispatchOnAfterUndelete(TriggerTypes.UndeleteRecords records);
    }

    // Add-ons - pick as many as you need

    global interface ParentQuery {
        Map<SObjectField, TriggerTypes.ParentFields> queryParentsOnAfterUndelete();
    }

    global interface RelatedQuery {
        Map<String, AfterUndelete.RecordsProvider> queryRelatedOnAfterUndelete();
    }

    global interface RecordsProvider {
        List<SObject> query(TriggerTypes.UndeleteRecords records);
        String keyOf(SObject row);
    }

    global interface OwnUnitOfWork {
        DML.Committable ownUnitOfWorkOnAfterUndelete();
    }

    global interface Bypassable {
        Boolean bypassOnAfterUndeleteWhen();
    }

    global interface Finalizer {
        void finalizeOnAfterUndelete(TriggerTypes.UndeleteRecords records);
    }

    global interface ContinueOnError {
    }

    // Marker

    global interface Handler {
    }

    // Implementation

    public class Operation extends TriggerOrchestrator.Operation {
        public override List<TriggerOrchestrator.HandlerExecutor> buildExecutors(TriggerOrchestrator orchestrator) {
            List<TriggerOrchestrator.HandlerExecutor> executors = new List<TriggerOrchestrator.HandlerExecutor>();

            for (AfterUndelete.Handler handler : ((TriggerOrchestrator.AfterUndelete) orchestrator.orchestrator).afterUndeleteHandlers()) {
                if (handler instanceof AfterUndelete.Writer) {
                    executors.add(new AfterUndelete.WriterExecutor((AfterUndelete.Writer) handler, orchestrator));
                } else if (handler instanceof AfterUndelete.Dispatcher) {
                    executors.add(new AfterUndelete.DispatcherExecutor((AfterUndelete.Dispatcher) handler, orchestrator));
                }
            }

            return executors;
        }
    }

    public class WriterExecutor extends TriggerOrchestrator.HandlerExecutor {
        private AfterUndelete.Writer writer;
        private TriggerOrchestrator.UnitOfWork unitOfWork;

        public WriterExecutor(AfterUndelete.Writer writer, TriggerOrchestrator orchestrator) {
            super(writer, orchestrator);

            this.writer = writer;
            this.parentDeclaration = new AfterUndelete.ParentDeclaration(this.writer);
            this.relatedLoader = new AfterUndelete.RelatedLoader(this.writer);
            this.unitOfWork = new AfterUndelete.UnitOfWorkResolver(this.writer).resolve(this.orchestrator.sharedUnitOfWork);
            this.handlerHooks = new AfterUndelete.HandlerHooks(this.writer);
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
                        this.handlerName + ' performed DML in writeOnAfterUndeleteWhen or writeOnAfterUndelete. Register that work in the unit of work.'
                    );
                }

                if (queriesAfter > queriesBefore) {
                    throw new TriggerTypes.TriggerLibException(
                        this.handlerName + ' performed SOQL in writeOnAfterUndeleteWhen or writeOnAfterUndelete. Move that query to a ParentQuery or a RelatedQuery.'
                    );
                }

                this.handlerHooks.finalize(this.qualifiedRecords);
                this.commitOwnUnitOfWork();
            } catch (Exception e) {
                this.handleException(e);
            }
        }

        private void write(TriggerTypes.TriggerRecord record) {
            if (this.writer.writeOnAfterUndeleteWhen(record)) {
                this.qualifiedRecords.add(record);
                this.writer.writeOnAfterUndelete(record, this.unitOfWork);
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
        private AfterUndelete.Dispatcher dispatcher;

        public DispatcherExecutor(AfterUndelete.Dispatcher dispatcher, TriggerOrchestrator orchestrator) {
            super(dispatcher, orchestrator);

            this.dispatcher = dispatcher;
            this.parentDeclaration = new AfterUndelete.ParentDeclaration(this.dispatcher);
            this.relatedLoader = new AfterUndelete.RelatedLoader(this.dispatcher);
            this.handlerHooks = new AfterUndelete.HandlerHooks(this.dispatcher);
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
                    throw new TriggerTypes.TriggerLibException(this.handlerName + ' performed DML in dispatchOnAfterUndeleteWhen. Move that work to an after undelete Writer.');
                }

                if (queriesAfter > queriesBefore) {
                    throw new TriggerTypes.TriggerLibException(
                        this.handlerName + ' performed SOQL in dispatchOnAfterUndeleteWhen. Move that query to a ParentQuery or a RelatedQuery.'
                    );
                }

                this.dispatch();
                this.handlerHooks.finalize(this.qualifiedRecords);
            } catch (Exception e) {
                this.handleException(e);
            }
        }

        private void qualify(TriggerTypes.TriggerRecord record) {
            if (this.dispatcher.dispatchOnAfterUndeleteWhen(record)) {
                this.qualifiedRecords.add(record);
            }
        }

        private void dispatch() {
            if (this.qualifiedRecords.isEmpty()) {
                return;
            }

            this.dispatcher.dispatchOnAfterUndelete(new TriggerTypes.UndeleteTriggerRecords(this.qualifiedRecords));
        }
    }

    public class ParentDeclaration extends TriggerOrchestrator.ParentDeclaration {
        private AfterUndelete.Handler handler;

        public ParentDeclaration(AfterUndelete.Handler handler) {
            this.handler = handler;
        }

        public override Map<SObjectField, TriggerTypes.ParentFields> getNewParentFields() {
            if (this.handler instanceof AfterUndelete.ParentQuery) {
                return ((AfterUndelete.ParentQuery) this.handler).queryParentsOnAfterUndelete();
            }

            return new Map<SObjectField, TriggerTypes.ParentFields>();
        }
    }

    public class RelatedLoader extends TriggerOrchestrator.RelatedLoader {
        private AfterUndelete.Handler handler;
        private Map<String, AfterUndelete.RecordsProvider> providers;

        public RelatedLoader(AfterUndelete.Handler handler) {
            this.handler = handler;
        }

        public override TriggerTypes.RelatedRecords queryRelated(String providerName) {
            if (!(this.handler instanceof AfterUndelete.RelatedQuery)) {
                return null;
            }

            if (this.providers == null) {
                this.providers = ((AfterUndelete.RelatedQuery) this.handler).queryRelatedOnAfterUndelete() ?? new Map<String, AfterUndelete.RecordsProvider>();
            }

            AfterUndelete.RecordsProvider provider = this.providers.get(providerName);

            if (provider == null) {
                return null;
            }

            TriggerTypes.UndeleteRecords undeleteRecords = new TriggerTypes.UndeleteTriggerRecords(this.records);
            TriggerTypes.ProvidedRecords related = new TriggerTypes.ProvidedRecords(this.mockedRowsOf(providerName) ?? provider.query(undeleteRecords));

            for (SObject row : related.getRecords()) {
                related.groupUnderKey(provider.keyOf(row), row);
            }

            return related;
        }
    }

    public class UnitOfWorkResolver extends TriggerOrchestrator.UnitOfWorkResolver {
        private AfterUndelete.Writer writer;

        public UnitOfWorkResolver(AfterUndelete.Writer writer) {
            this.writer = writer;
        }

        public override TriggerOrchestrator.UnitOfWork resolve(TriggerOrchestrator.UnitOfWork sharedUnitOfWork) {
            if (this.writer instanceof AfterUndelete.OwnUnitOfWork) {
                return new TriggerOrchestrator.UnitOfWork(((AfterUndelete.OwnUnitOfWork) this.writer).ownUnitOfWorkOnAfterUndelete());
            }

            if (this.writer instanceof AfterUndelete.ContinueOnError) {
                return new TriggerOrchestrator.UnitOfWork();
            }

            return sharedUnitOfWork;
        }
    }

    public class HandlerHooks extends TriggerOrchestrator.HandlerHooks {
        private AfterUndelete.Handler handler;

        public HandlerHooks(AfterUndelete.Handler handler) {
            this.handler = handler;
        }

        public override Boolean isBypassedByAddOn() {
            return (this.handler instanceof AfterUndelete.Bypassable && ((AfterUndelete.Bypassable) this.handler).bypassOnAfterUndeleteWhen());
        }

        public override void finalize(List<TriggerTypes.TriggerRecord> qualifiedRecords) {
            if (qualifiedRecords.isEmpty() || !(this.handler instanceof AfterUndelete.Finalizer)) {
                return;
            }

            ((AfterUndelete.Finalizer) this.handler).finalizeOnAfterUndelete(new TriggerTypes.UndeleteTriggerRecords(qualifiedRecords));
        }

        public override Boolean continuesOnError() {
            return this.handler instanceof AfterUndelete.ContinueOnError;
        }
    }

    public class MockedContext extends TriggerOrchestrator.MockedContext implements TriggerOrchestrator.AfterUndeleteMockable, TriggerOrchestrator.AfterUndelete {
        public MockedContext() {
            super(System.TriggerOperation.AFTER_UNDELETE);
        }

        public TriggerOrchestrator.AfterUndeleteMockable with(SObject row) {
            return this.with(new List<SObject>{ row });
        }

        public TriggerOrchestrator.AfterUndeleteMockable with(List<SObject> rows) {
            this.newRecords.addAll(this.assignIds(rows));

            return this;
        }

        public TriggerOrchestrator.AfterUndeleteMockable withParent(SObjectField lookupField, SObject parent) {
            return this.withParent(lookupField, new List<SObject>{ parent });
        }

        public TriggerOrchestrator.AfterUndeleteMockable withParent(SObjectField lookupField, List<SObject> parents) {
            this.addParents(lookupField, parents);
            return this;
        }

        public TriggerOrchestrator.AfterUndeleteMockable withRelated(String providerName, SObject row) {
            return this.withRelated(providerName, new List<SObject>{ row });
        }

        public TriggerOrchestrator.AfterUndeleteMockable withRelated(String providerName, List<SObject> rows) {
            this.addRelated(providerName, rows);
            return this;
        }

        public List<AfterUndelete.Handler> afterUndeleteHandlers() {
            if (this.handler instanceof TriggerOrchestrator.AfterUndelete) {
                return ((TriggerOrchestrator.AfterUndelete) this.handler).afterUndeleteHandlers();
            }

            return new List<AfterUndelete.Handler>{ (AfterUndelete.Handler) this.handler };
        }
    }
}
