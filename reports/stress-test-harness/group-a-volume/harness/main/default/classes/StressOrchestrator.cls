public without sharing class StressOrchestrator implements TriggerOrchestrator.BeforeInsert, TriggerOrchestrator.AfterInsert, TriggerOrchestrator.BeforeUpdate, TriggerOrchestrator.AfterUpdate, TriggerOrchestrator.BeforeDelete, TriggerOrchestrator.AfterDelete, TriggerOrchestrator.AfterUndelete {
    public List<BeforeInsert.Handler> beforeInsertHandlers() {
        List<BeforeInsert.Handler> handlers = new List<BeforeInsert.Handler>();
        for (Object handler : StressRegistry.handlersFor(System.TriggerOperation.BEFORE_INSERT)) {
            handlers.add((BeforeInsert.Handler) handler);
        }
        return handlers;
    }

    public List<AfterInsert.Handler> afterInsertHandlers() {
        List<AfterInsert.Handler> handlers = new List<AfterInsert.Handler>();
        for (Object handler : StressRegistry.handlersFor(System.TriggerOperation.AFTER_INSERT)) {
            handlers.add((AfterInsert.Handler) handler);
        }
        return handlers;
    }

    public List<BeforeUpdate.Handler> beforeUpdateHandlers() {
        List<BeforeUpdate.Handler> handlers = new List<BeforeUpdate.Handler>();
        for (Object handler : StressRegistry.handlersFor(System.TriggerOperation.BEFORE_UPDATE)) {
            handlers.add((BeforeUpdate.Handler) handler);
        }
        return handlers;
    }

    public List<AfterUpdate.Handler> afterUpdateHandlers() {
        List<AfterUpdate.Handler> handlers = new List<AfterUpdate.Handler>();
        for (Object handler : StressRegistry.handlersFor(System.TriggerOperation.AFTER_UPDATE)) {
            handlers.add((AfterUpdate.Handler) handler);
        }
        return handlers;
    }

    public List<BeforeDelete.Handler> beforeDeleteHandlers() {
        List<BeforeDelete.Handler> handlers = new List<BeforeDelete.Handler>();
        for (Object handler : StressRegistry.handlersFor(System.TriggerOperation.BEFORE_DELETE)) {
            handlers.add((BeforeDelete.Handler) handler);
        }
        return handlers;
    }

    public List<AfterDelete.Handler> afterDeleteHandlers() {
        List<AfterDelete.Handler> handlers = new List<AfterDelete.Handler>();
        for (Object handler : StressRegistry.handlersFor(System.TriggerOperation.AFTER_DELETE)) {
            handlers.add((AfterDelete.Handler) handler);
        }
        return handlers;
    }

    public List<AfterUndelete.Handler> afterUndeleteHandlers() {
        List<AfterUndelete.Handler> handlers = new List<AfterUndelete.Handler>();
        for (Object handler : StressRegistry.handlersFor(System.TriggerOperation.AFTER_UNDELETE)) {
            handlers.add((AfterUndelete.Handler) handler);
        }
        return handlers;
    }
}
