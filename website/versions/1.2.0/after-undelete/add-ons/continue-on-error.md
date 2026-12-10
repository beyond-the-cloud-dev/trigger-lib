---
template: add-on
context: AfterUndelete
interface: ContinueOnError
description: Log and swallow an after undelete Writer's or Dispatcher's exceptions so later handlers run and the restore goes on.
---

# AfterUndelete.ContinueOnError

Log and swallow the handler's exceptions, so later handlers still run and the restore goes on.

**Signature**

```apex
public interface ContinueOnError {
}
```

`AfterUndelete.ContinueOnError` has no methods: implementing it is the whole opt-in.


**Example**

::: code-group

```apex [Skeleton]
public with sharing class ContactWriter implements AfterUndelete.Writer, AfterUndelete.ContinueOnError {
    public Boolean writeOnAfterUndeleteWhen(TriggerTypes.UndeleteRecord record) {
        return record.isNotNull(Contact.AccountId);
    }

    public void writeOnAfterUndelete(TriggerTypes.UndeleteRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        unitOfWork.toInsert(new Task(WhatId = ((Contact) record.getNewSObject()).AccountId, Subject = 'Review contact'));
    }
}
```


:::

## Rules {#rules}

- **The handler stops for the chunk.** After an exception, it skips its remaining records and its Finalizer.
- **A Writer gets the automatic unit of work.** Unless it implements OwnUnitOfWork, its writes commit right after it. When it throws, its registrations are discarded. Each commit is one more DML statement per chunk and runs the triggers of the records it saves: ten such Writers that update one parent save it ten times.
- **Add a [Logger](/1.2.0/guide/error-handling#logger).** Without one, a swallowed exception leaves no trace.

::: warning
Some errors still fail the restore. [Library exceptions](/1.2.0/api/trigger-orchestrator#triggerlibexception), `System.LimitException`, the `FinalException` from writing a trigger row and exceptions outside the handler's own methods, such as `bypassOnAfterUndeleteWhen()` or the final commit, are never swallowed.
:::
