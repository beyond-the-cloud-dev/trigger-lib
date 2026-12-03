---
template: add-ons
context: BeforeUpdate
description: Add-ons for before update handlers - current and previous parents, related records, bypass, recursion limit, finalizer and error handling.
---

# Add-ons in BeforeUpdate

Implement as many as you need next to your role interface.

## Available {#available}

- [ParentQuery](/1.1.0/before-update/add-ons/parent-query): load lookup parent fields; read them with `getNewParent`.
- [PriorParentQuery](/1.1.0/before-update/add-ons/prior-parent-query): load the parent the old row pointed to; read it with `getOldParent`.
- [RelatedQuery](/1.1.0/before-update/add-ons/related-query): query children, siblings or other records once per handler per run; read them with `getRelated`.
- [Bypassable](/1.1.0/before-update/add-ons/bypassable): skip this handler for the chunk when a condition holds.
- [RecursionGuard](/1.1.0/before-update/add-ons/recursion-guard): skip a record at your own recursion depth and log an error, instead of only logging at 3. Populator only.
- [Finalizer](/1.1.0/before-update/add-ons/finalizer): run once per chunk with the qualified records.
- [ContinueOnError](/1.1.0/before-update/add-ons/continue-on-error): log and swallow this handler’s exceptions.

