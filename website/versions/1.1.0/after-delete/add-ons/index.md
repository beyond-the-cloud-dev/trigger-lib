---
template: add-ons
context: AfterDelete
description: Add-ons for after delete handlers - former parent fields, related records, own unit of work, bypass, finalizer and error handling.
---

# Add-ons in AfterDelete

Implement as many as you need next to your role interface.

## Available {#available}

- [PriorParentQuery](/1.1.0/after-delete/add-ons/prior-parent-query): load the parent the old row pointed to; read it with `getOldParent`.
- [RelatedQuery](/1.1.0/after-delete/add-ons/related-query): query children, siblings or other records once per handler per run; read them with `getRelated`.
- [OwnUnitOfWork](/1.1.0/after-delete/add-ons/own-unit-of-work): give the handler its own unit of work, committed right after it. Writer only.
- [Bypassable](/1.1.0/after-delete/add-ons/bypassable): skip this handler for the chunk when a condition holds.
- [Finalizer](/1.1.0/after-delete/add-ons/finalizer): run once per chunk with the qualified records.
- [ContinueOnError](/1.1.0/after-delete/add-ons/continue-on-error): log and swallow this handler’s exceptions.

