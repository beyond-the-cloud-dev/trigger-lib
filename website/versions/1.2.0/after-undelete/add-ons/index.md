---
template: add-ons
context: AfterUndelete
description: Add-ons for after undelete handlers - parent fields, related records, own unit of work, bypass, finalizer and error handling.
---

# Add-ons in AfterUndelete

Implement as many as you need next to your role interface.

## Available {#available}

- [ParentQuery](/1.2.0/after-undelete/add-ons/parent-query): load lookup parent fields; read them with `getNewParent`.
- [RelatedQuery](/1.2.0/after-undelete/add-ons/related-query): query children, siblings or other records once per handler per run; read them with `getRelated`.
- [OwnUnitOfWork](/1.2.0/after-undelete/add-ons/own-unit-of-work): give the handler its own unit of work, committed right after it. Writer only.
- [Bypassable](/1.2.0/after-undelete/add-ons/bypassable): skip this handler for the chunk when a condition holds.
- [Finalizer](/1.2.0/after-undelete/add-ons/finalizer): run once per chunk with the qualified records.
- [ContinueOnError](/1.2.0/after-undelete/add-ons/continue-on-error): log and swallow this handler’s exceptions.

