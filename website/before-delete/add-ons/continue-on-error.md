---
template: add-on
context: BeforeDelete
interface: ContinueOnError
description: Let a before delete Validator or Writer fail without failing the delete - its exception is logged and swallowed.
---

# BeforeDelete.ContinueOnError

Log and swallow the handler's exceptions, so later handlers still run and the delete goes on.

**Signature**

<!--@include: @/_parts/generated/before-delete/continue-on-error/signature.md-->

**Example**

::: code-group

<!--@include: @/_parts/generated/before-delete/continue-on-error/skeleton.md-->

:::

## Rules {#rules}

- **The rest of the handler is skipped.** After an exception, this handler's remaining records and its Finalizer are skipped. An exception in a provider stops the handler where the provider is first read.
- **A Writer gets the automatic unit of work.** Unless it implements OwnUnitOfWork, its writes commit right after it, so a failure never touches other Writers' writes. Each commit is one more DML statement per chunk and runs the triggers of the records it saves: ten such Writers that update one parent save it ten times.
- **Some errors still fail the delete.** [Library exceptions](/api/trigger-orchestrator#triggerlibexception), `System.LimitException` and exceptions outside the handler's own methods, such as `bypassOnBeforeDeleteWhen()`, `queryPriorParentsOnBeforeDelete()` or the final commit, are never swallowed.
- **Add a [Logger](/guide/error-handling#logger).** Without one, a swallowed exception leaves no trace.

::: warning
Never add it to a Validator that guards a delete. A swallowed exception means no error is attached, so the record is deleted.
:::
