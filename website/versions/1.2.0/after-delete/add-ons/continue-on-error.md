---
template: add-on
context: AfterDelete
interface: ContinueOnError
description: Keep a delete going when an after delete Writer or Dispatcher fails - log and swallow its exception so later handlers still run.
---

# AfterDelete.ContinueOnError

Log and swallow the handler's exceptions, so later handlers still run and the delete goes on.

**Signature**

```apex
public interface ContinueOnError {
}
```

`AfterDelete.ContinueOnError` has no methods: implementing it is the whole opt-in.


**Example**

::: code-group

```apex [Skeleton]
public with sharing class ContactWriter implements AfterDelete.Writer, AfterDelete.ContinueOnError {
    public Boolean writeOnAfterDeleteWhen(TriggerTypes.DeleteRecord record) {
        return record.isNotNull(Contact.AccountId);
    }

    public void writeOnAfterDelete(TriggerTypes.DeleteRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        unitOfWork.toInsert(new Task(WhatId = ((Contact) record.getOldSObject()).AccountId, Subject = 'Review contact'));
    }
}
```


:::

## Rules {#rules}

- **The handler stops for the chunk.** Its other records and its Finalizer are skipped.
- **Add a [Logger](/1.2.0/guide/error-handling#logger).** Without one, a swallowed exception leaves no trace.
- **A Writer gets the automatic unit of work.** Unless it implements OwnUnitOfWork, its writes commit right after it, so a failure never touches other Writers' writes. Each commit is one more DML statement per chunk and runs the triggers of the records it saves: ten such Writers that update one parent save it ten times.

::: warning
Some errors still fail the delete. [Library exceptions](/1.2.0/api/trigger-orchestrator#triggerlibexception), `System.LimitException`, the `FinalException` from writing a trigger row and exceptions outside the handler's own methods, such as `bypassOnAfterDeleteWhen()` or the final commit, are never swallowed.
:::
