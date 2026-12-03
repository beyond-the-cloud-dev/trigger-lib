---
template: add-ons
context: AfterUpdate
description: Add-ons for after update handlers - parent fields, previous parents, related records, own unit of work, bypass, recursion guard, finalizer and error handling.
---

# Add-ons in AfterUpdate

Implement as many as you need next to your role interface.

## Available {#available}

- [ParentQuery](/1.1.0/after-update/add-ons/parent-query): load lookup parent fields; read them with `getNewParent`.
- [PriorParentQuery](/1.1.0/after-update/add-ons/prior-parent-query): load the parent the old row pointed to; read it with `getOldParent`.
- [RelatedQuery](/1.1.0/after-update/add-ons/related-query): query children, siblings or other records once per handler per run; read them with `getRelated`.
- [OwnUnitOfWork](/1.1.0/after-update/add-ons/own-unit-of-work): give the handler its own unit of work, committed right after it. Writer only.
- [Bypassable](/1.1.0/after-update/add-ons/bypassable): skip this handler for the chunk when a condition holds.
- [RecursionGuard](/1.1.0/after-update/add-ons/recursion-guard): skip a record at your own recursion depth and log an error, instead of only logging at 3.
- [Finalizer](/1.1.0/after-update/add-ons/finalizer): run once per chunk with the qualified records.
- [ContinueOnError](/1.1.0/after-update/add-ons/continue-on-error): log and swallow this handler’s exceptions.

