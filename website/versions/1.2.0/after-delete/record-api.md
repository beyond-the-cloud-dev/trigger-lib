---
template: record-api
context: AfterDelete
description: What an after delete handler receives - DeleteRecord and DeleteRecords - with every method.
---

# Record API in AfterDelete

## Record {#record}

Type: `TriggerTypes.DeleteRecord`. Predicates read the old row and never throw on null.

| Method | In AfterDelete |
|---|---|
| `getId()` | the record Id |
| `get(field)` | a field value of the `Trigger.old` row |
| `getOldSObject()` | the `Trigger.old` row, read-only |
| `getOldParent(lookupField)` | the old row's parent, loaded by PriorParentQuery, or `null` |
| `getRelated(providerName)` | rows from a RelatedQuery provider |
| `isRecordType(recordTypeDeveloperName)`, `isNotRecordType` | record type developer name matches / differs |
| `equals(field, value)`, `doesNotEqual` | equal / different; text ignores case |
| `isIn(field, values)`, `isNotIn` | equal to one of the values / to none; text ignores case |
| `contains(field, value)`, `doesNotContain`, `startsWith`, `endsWith` | text match; case-sensitive |
| `isNull(field)`, `isNotNull` | null / not null |
| `isEmpty(field)`, `isNotEmpty` | null or `''` / neither |
| `isBlank(field)`, `isNotBlank` | null, `''` or whitespace / none |
| `isTrue(field)`, `isFalse` | `true` / `false` |
| `greaterThan(field, value)`, `greaterThanOrEqualTo`, `lessThan`, `lessThanOrEqualTo` | number or date comparison; false for null |


## Records {#records}

Type: `TriggerTypes.DeleteRecords`. `RecordsProvider.query` gets the whole chunk. `dispatchOnAfterDelete` and `finalizeOnAfterDelete` get the qualified records.

| Method | In AfterDelete |
|---|---|
| `getIds()` | the record Ids |
| `getIdsOf(field)` | non-null Ids in a lookup or Id field |
| `getIdsOf(relationshipName, field)` | Ids in a field of a parent loaded by PriorParentQuery |
| `getValuesOf(field)` | non-null values of a field, as text |
| `getValuesOf(relationshipName, field)` | values of a field of a parent loaded by PriorParentQuery, as text |
| `getRecords()` | the records, as `DeleteRecord` |
| `size()` | the number of records |


## Rules {#rules}

- **Ids without rows.** `getId()` and `getIds()` return the deleted Ids, but SOQL no longer finds those rows. Key queries by `getIdsOf(Contact.AccountId)`.
- **Lookups hold only the Id.** `((Contact) record.getOldSObject()).Account` is null. Declare a [PriorParentQuery](/1.2.0/after-delete/add-ons/prior-parent-query) and read `record.getOldParent(Contact.AccountId)`.
- **`0` and `false` are values.** They are not null, empty or blank.
