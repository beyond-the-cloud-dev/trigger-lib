---
template: add-ons
context: BeforeInsert
description: Add-ons for before insert handlers - parent fields, related records, bypass, finalizer and error handling.
---

# Add-ons in BeforeInsert

Implement as many as you need next to your role interface.

## Available {#available}

- [ParentQuery](/1.2.0/before-insert/add-ons/parent-query): load lookup parent fields; read them with `getNewParent`.
- [RelatedQuery](/1.2.0/before-insert/add-ons/related-query): query children, siblings or other records once per handler per run; read them with `getRelated`.
- [Bypassable](/1.2.0/before-insert/add-ons/bypassable): skip this handler for the chunk when a condition holds.
- [Finalizer](/1.2.0/before-insert/add-ons/finalizer): run once per chunk with the qualified records.
- [ContinueOnError](/1.2.0/before-insert/add-ons/continue-on-error): log and swallow this handler’s exceptions.

