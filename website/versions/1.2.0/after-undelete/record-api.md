---
template: record-api
context: AfterUndelete
description: What an after undelete handler receives - UndeleteRecord and UndeleteRecords - with every method.
---

# Record API in AfterUndelete

## Record {#record}

Type: `TriggerTypes.UndeleteRecord`. Predicates read the new row and never throw on null.

| Method | In AfterUndelete |
|---|---|
| `getId()` | the record Id |
| `get(field)` | a field value of the `Trigger.new` row |
| `getNewSObject()` | the `Trigger.new` row, read-only |
| `getNewParent(lookupField)` | the parent loaded by ParentQuery, or `null` |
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

Type: `TriggerTypes.UndeleteRecords`. `RecordsProvider.query` gets the whole chunk. `dispatchOnAfterUndelete` and `finalizeOnAfterUndelete` get the qualified records.

| Method | In AfterUndelete |
|---|---|
| `getIds()` | the record Ids |
| `getIdsOf(field)` | non-null Ids in a lookup or Id field |
| `getIdsOf(relationshipName, field)` | Ids in a field of a parent loaded by ParentQuery |
| `getValuesOf(field)` | non-null values of a field, as text |
| `getValuesOf(relationshipName, field)` | values of a field of a parent loaded by ParentQuery, as text |
| `getRecords()` | the records, as `UndeleteRecord` |
| `size()` | the number of records |


## Rules {#rules}

- **No change detection.** The record holds the values it had when it was deleted.
- **Reject with `addError`.** `record.getNewSObject().addError(…)` keeps that record in the Recycle Bin.
- **`0` and `false` are values.** They are not null, empty or blank.
