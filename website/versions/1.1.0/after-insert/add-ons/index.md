---
template: add-ons
context: AfterInsert
description: Add-ons for after insert handlers - parent fields, related records, own unit of work, bypass, finalizer and error handling.
---

# Add-ons in AfterInsert

Implement as many as you need next to your role interface.

## Available {#available}

- [ParentQuery](/1.1.0/after-insert/add-ons/parent-query): load lookup parent fields; read them with `getNewParent`.
- [RelatedQuery](/1.1.0/after-insert/add-ons/related-query): query children, siblings or other records once per handler per run; read them with `getRelated`.
- [OwnUnitOfWork](/1.1.0/after-insert/add-ons/own-unit-of-work): give the handler its own unit of work, committed right after it. Writer only.
- [Bypassable](/1.1.0/after-insert/add-ons/bypassable): skip this handler for the chunk when a condition holds.
- [Finalizer](/1.1.0/after-insert/add-ons/finalizer): run once per chunk with the qualified records.
- [ContinueOnError](/1.1.0/after-insert/add-ons/continue-on-error): log and swallow this handler’s exceptions.

