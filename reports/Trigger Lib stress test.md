# Trigger Lib stress test

2026-12-02. Code under test: `force-app` at 4981974 (v1.1.0 plus bypass permission), with the bundled DML Lib and SOQL Lib.

## How it was run

- **Orgs:** three one-day scratch orgs from the sprofs05 Dev Hub, one per scenario group, plus my own probes. About 170 scenario runs, all as anonymous Apex in a rolled-back savepoint, so with synchronous limits.
- **Harness:**
  - One generic orchestrator on the triggers of 8 objects.
  - A registry that sets the handler list for each scenario.
  - Six generated handler families of 200 distinct classes each: Populators, Validators, Writers, Dispatchers, RelatedQuery readers and ParentQuery readers.
  - About 60 scenario handlers, a counting Logger, and the same logic hand-written as a baseline.
- **Where it lives:** `reports/stress-test-harness/`, with a README to run it again.
- **Limit enforcement:** the scratch orgs stopped CPU at 13–16 s, not 10 s ("Maximum CPU time: 15000 out of 10000"), and never stopped at the heap limit (41 MB was allocated without an error). So CPU above 10 s and heap above 6 MB are measured usage against the documented limits. A stricter org would fail earlier.
- **Noise:** CPU varies by ±20–30% between runs.

Verdicts: **BUG** is a defect in the library. **DESIGN RISK** is behaviour that is designed or documented but breaks a realistic workload. **KNOWN** was already documented or in the feature-request report.

## Summary

| # | Finding | Verdict | Effect |
|---|---|---|---|
| 1 | Two Validators reject the same record | BUG | The whole chunk fails with a TriggerLibException; with partial success, 0 of 200 rows save |
| 2 | Each recursion error rebuilds the chunk's Id set | BUG (performance) | About 2.5 ms per error at 200 rows; a recursion loop dies on CPU before the depth error, with nothing logged |
| 3 | `Logger.flush()` re-enters itself | BUG | A Logger that writes records turns one swallowed error into "maximum trigger depth exceeded" |
| 4 | Recursion counts in bulk loads | DESIGN RISK | Guarded handlers skip up to 70% of legitimate parent changes, including the final values |
| 5 | Cost of registering on the unit of work | DESIGN RISK | 0.4–0.6 ms per `toUpdate`; 100 Writers on one record cost 9.4 s for one chunk |
| 6 | ContinueOnError Writers commit one by one | DESIGN RISK | 100 of them: 101 DML statements and 13.4 s for 200 rows |
| 7 | Enqueuing Dispatchers in Queueable and Batch callers | DESIGN RISK | `Too many queueable jobs added to the queue: 2`; the save rolls back |
| 8 | Lost updates from the deferred shared commit | DESIGN RISK | 6 instead of 106, and 100 instead of 200, with no error |
| 9 | Upserts never merge | DESIGN RISK | A summary-per-parent upsert fails the whole save |
| 10 | Bypass scope | DESIGN RISK | A bypass inside an action does nothing; one left set leaks; one cleared in `finally` leaks after a depth failure |
| 11 | One class registered several times | DESIGN RISK | The 4th instance logs a recursion error on the first save and is skipped with a guard |
| 12 | Heap kept for the whole transaction | DESIGN RISK | Every committed row stays in heap (6.1 MB for 1,000 rows with 6 KB text) |
| 13 | Library overhead per handler and record | DESIGN RISK (minor) | 2.5–15× hand-written code per handler and record, about 2.5× for a whole statement; a 10-handler mix fits about 6,500 rows per statement |

The library held up on trigger depth, cascade correctness, query counts and the guards (see [What held up](#what-held-up)).

---

## Bugs

### 1. Two Validators rejecting the same record fail the whole chunk

- **Where:**
  - `BeforeInsert.cls:187-195`
  - `BeforeUpdate.cls:213-219`
  - `BeforeDelete.cls:123-129`
- **What the code does:** each ValidatorExecutor compares `getErrors().size()` before and after the error method.
- **Why that fails:** the platform keeps one error per field key, and all record-level errors share one key. A second `addError` on a key that already has an error replaces the message, and the size stays the same. Probed outside and inside a trigger: the sizes went 1→1, and 1, 2, 3, 3, 3 for a mixed sequence.
- **Result:** the library throws
  `TriggerTypes.TriggerLibException: V002 qualified a record in addErrorOnBeforeInsertWhen but attached no error in addErrorOnBeforeInsert.`

| Setup, one record that breaks every rule | Result |
|---|---|
| 1 Validator, any error | rejected with its message |
| 2 or 3 Validators, record-level errors, same or different messages | TriggerLibException |
| 2 or 3 Validators, field-level errors on the same field | TriggerLibException |
| 2 or 3 Validators, errors on different fields | rejected with its messages |
| Record-level first, then the same field | the third Validator throws |

- **Contexts:** the same in before insert, before update and before delete.
- **Blast radius:**
  - `Database.insert/update/delete(200 rows, false)` with 1 row breaking 2 rules: **0 saved, 200 failed** with `CANNOT_INSERT_UPDATE_ACTIVATE_ENTITY`, and no retry. With 400 rows, all of chunk 1 fails and chunk 2 saves. A Data Loader batch loses all 200 rows because of one bad row.
  - 100 Validators × 200 rows, every row breaking 2 record-level rules: all 200 fail with an exception naming one Validator.
  - Any earlier error on the same key triggers it, not only a second library Validator. The case seen was legacy trigger code in the same trigger that adds an error before the library's Validator: 200 of 200 fail. A before-save Flow error is likely the same, but that was inferred from the code, not run.
  - A Validator with ContinueOnError still rethrows the TriggerLibException.
- **Fix, checked on a scratch-org copy:** after the error method, check `record.getNewSObject().hasErrors()` (`getOldSObject()` in before delete).
  - With it, 199 of 200 save and the bad row gets its own message.
  - A Validator that qualifies a clean row and attaches nothing still throws.
  - Counting `addError` calls on `TriggerRecord`, the fix from 2026-09-26 that never reached a commit, also works.
- **Minimal reproduction:** two Validators in `beforeInsertHandlers()` that both qualify a record and call `record.addError('…')`, then insert that record.
- **Status (2026-12-02):** fixed in the working tree with the `hasErrors()` check in `force-app` and `package`, not committed.
  - Regression tests: `validatorWhenRecordIsAlreadyRejected` and `validatorWhenFieldIsAlreadyRejected` in the three before-context test classes. They fail on HEAD and pass with the fix.
  - Library tests: 796 of 796 pass in both trees.
  - Rerun of the partial-save scenarios with real DML: 199 of 200 rows save in all three contexts.

### 2. Each recursion error rebuilds the chunk's Id set

- **Where:** `TriggerError.withContext` → `setRecordIds` (`TriggerOrchestrator.cls:613-626`) loops over every record of the chunk. The update executors call it once for every record that arrives at the depth, inside the record loop, so a run costs O(chunk²).
- **Cost:**
  - Building 200 Id sets of 200 records takes 491 ms; creating the 200 exceptions takes 5 ms.
  - In place, that is about 2.1–2.5 ms per logged error at 200 rows.
- **Effect:**
  - 4th update of the same 200 rows: with 5 unguarded Dispatchers, 1,000 errors and 2.1–2.4 s, against 0.13–0.16 s for passes 1–3. With 20 Dispatchers, 4,000 errors and 9.2 s.
  - Self-updating Writer without a change gate, 200 records: 2,600 errors and 11.7 s of CPU before the platform's depth error.
  - Two such Writers on 200 records: the request died with `UNKNOWN_EXCEPTION` and returned no log; this is likely a CPU kill (120 records already used 9.6 s and 160 used 12.3 s). The catchable depth error turns into an uncatchable CPU failure, and nothing is logged.
  - The roll-up load in finding 4: 1,400 errors added 3.1 s.
- **Fix:** build the Id set once per run, for example on `TriggerContext`, and share it between errors. Or carry only the offending record's Id; the message already names it.
- **Status (2026-12-02):** fixed in the working tree with the second option, not committed.
  - What changed: a recursion error's `getRecordIds()` holds only the record that reached the depth. Handler exceptions still carry the whole chunk. The API docs line is updated.
  - Rerun of the 4th-update scenario, 200 rows:
    - 5 Dispatchers: 2.1–2.4 s → 0.29–0.34 s.
    - 20 Dispatchers: 9.2 s → 0.73 s.
    - Each error now carries 1 Id instead of 200.

### 3. `Logger.flush()` re-enters itself

- **Where:** `finalizeTransactionChunk` pops the operation and then flushes. During `flush()` the stack is empty, so a trigger that the flush fires is a new outermost run, and that run calls `flush()` again.
- **Reproduction:**
  - Setup: `flush()` inserts a log record of an object that has a Trigger Lib trigger, and clears its buffer only after the insert.
  - Trigger: one error that ContinueOnError swallows.
  - Result: 16 nested flushes, and the save fails with `maximum trigger depth exceeded`.
  - Clearing the buffer before the insert avoids the loop, but `flush()` is still re-entered twice: 4 calls for one save instead of 2.
- **Who is affected:** the documented Logger publishes an event, which fires no trigger, so it is safe. A Logger that writes a custom log object is exposed in any org that puts every object on Trigger Lib.
- **Fix:** a static guard while flushing, or flush before the outermost operation is popped.
- **Status (2026-12-02):** not fixing. The author doesn't expect Trigger Lib on a log object, and the documented Logger publishes events, which are safe.
- **Script:** `base/scripts/l03-flush-reentry.apex`.

---

## Design risks

### 4. Recursion counts in bulk loads drop legitimate updates

The counts are per transaction and documented ("separate updates of the same record count too"). These are the normal workloads that hit them:

- **Roll-up Writer, 1,000 children inserted under 1 parent:**
  - The parent is updated once per child chunk, 5 times.
  - Unguarded: 2 errors.
  - RecursionGuard 3: the last 2 changes never reach the handler, including the final value.
  - RecursionGuard 2: 3 changes are skipped.
- **Roll-up summary field (no developer DML), 1,000 details under 1 master:** the master's update triggers fire once per detail chunk, with the same counts.
- **2,000 children over 200 parents, unsorted:**
  - Every parent changes 10 times. A Dispatcher guarded at 3 acted on **600 of 2,000 changes (70% skipped)**, logged 1,400 errors and took 7.0 s, against 3.9 s unguarded.
  - The same rows sorted by parent: 1.6 s, 0 errors.
  - The roll-up values are correct; what is lost is every downstream reaction to the last 7 changes, for example a sync of the final total.
- **Five separate updates of one record in a Queueable:** unguarded, 2 errors; guarded at 3, updates 4 and 5 are skipped.
- **Errors without a qualifying change:** after 3 qualifying passes, every later arrival logs an error even when the predicate would return false (B9b).

**Suggestion:** count real re-entry, a record coming back while its own run is still on the stack, not passes per transaction. Otherwise, warn on the RecursionGuard page that guarded handlers miss final values in bulk loads and roll-up recalculations.

**Status (2026-12-02):** presented with two options; the author moved on without choosing.
- Option 1: keep the per-transaction count and add a warning to the docs.
- Option 2: reset the counts when the outermost run ends. That also closes feature request #2, but breaks "one pass per transaction".

### 5. Registering on the unit of work costs 0.2–0.6 ms per call

| Measured over 2,000 calls, outside a trigger | per call |
|---|---|
| Build the SObject | 13–17 µs |
| `toUpdate` of a new Id | 193 µs |
| `toUpdate` merged into an Id already registered | 390–560 µs |
| `TriggerOrchestrator.UnitOfWork.toUpdate`, same Id | 346–497 µs |
| Hand-written `Map<Id, SObject>` merge | 22 µs |

- **N Writers, each registering one `toUpdate` per row, 200 children of one parent:**
  - N=10: 1.2 s, against 0.19 s for the same predicates without writing.
  - N=50: 6.4 s.
  - N=100: 9.4 s.
  - N=150: over the CPU limit.
  - The parent's final value is always the last Writer's, as documented.
- **200 children with 200 different parents:** the same 575–620 µs per registration.
- **Inserts:** about 0.35 ms per row more than a plain insert. Registration takes 129–180 ms per 1,200 rows; the commit, with temporary Ids, the dependency graph and a bucket key per record, takes 684–716 ms, against 404–417 ms for a plain insert.
- **About 20,000 registrations use the whole synchronous CPU budget.**
- **Causes, from the DML Lib code, with sub-costs measured:**
  - Every `toUpdate`/`toInsert` creates a new `DmlOperation`, with `UUID.randomUUID()` at 22 µs, even when its bucket exists and the new one is discarded.
  - `bucketKey()` builds its string 2–3 times per call.
  - Each merge calls `getDescribe().fields.getMap()` (62 µs) and `getPopulatedFieldsAsMap()` (17 µs).
- **Fix, in DML Lib:** reuse the operation per bucket key, create the UUID lazily, and cache the field map per SObjectType.

### 6. ContinueOnError Writers commit one by one

- **Why:** a ContinueOnError Writer gets its own unit, committed right after it, as documented.
- **Scale:** 100 such Writers each updating the parent, 200 rows:
  - 101 DML statements and 200 nested runs
  - **13.4 s CPU** for one chunk
  - a second chunk would pass the 150-statement limit
- **Logging:** each logged error carries all 200 Ids of the chunk. 1,000 rows with registrations hit the CPU limit inside `TriggerError.setRecordIds` (finding 2).
- **On a Validator:** after a throw, the remaining rows of the chunk go unvalidated. In the run, 2 INVALID rows saved. The docs already say never to do this.
- **Status (2026-12-02):** docs-only fix, not committed. The cost per ContinueOnError Writer is now on the five Writer ContinueOnError pages, in Errors & Logging and under DML Cost: one DML statement per chunk, the saved records' triggers once per Writer, and about 2,600 rows per save with ten such Writers.

### 7. Enqueuing Dispatchers fail in Queueable and Batch callers

- **The limit:** asynchronous Apex can call `System.enqueueJob` once per transaction. The Dispatcher recipe enqueues once per Dispatcher per chunk.

| Caller | Dispatchers that enqueue | Rows | Result |
|---|---|---|---|
| Anonymous Apex (synchronous) | 2 | 1 | OK, 2 jobs |
| Queueable | 1 | 1 | OK |
| Queueable | 2 | 1 | Failed: `Too many queueable jobs added to the queue: 2`, update rolled back |
| Queueable | 1 | 400 (2 chunks) | Failed, same message |
| Batch, scope 400 | 1 | 400 | `First error: Too many queueable jobs added to the queue: 2` |

- **Docs:** the Dispatcher pages mention only the 50-job limit of a synchronous transaction.
- **Why it matters:** batch jobs and integrations that save more than 200 rows, or that touch an object with two enqueuing Dispatchers, fail outright.
- **What helps:**
  - Document the limit now.
  - An aggregated async hand-off, one job per transaction, fits the AsyncWriter design.
- **Scripts:** `base/lead/` and `base/scripts/l01-setup.apex`, `l02-async.apex`.
- **Status (2026-12-02):** docs-only fix, not committed. The four Dispatcher pages now state the one-job limit in a Queueable or a Batch `execute`, quote the error, and point to [Async Lib](https://async.beyondthecloud.dev/).

### 8. Lost updates from the deferred shared commit

- **The pattern:** a Writer registers a value computed from a snapshot. Anything that writes the same field before the shared commit is then overwritten.
- **Measured cases:**
  - **Stale snapshot:** the parent counter starts at 5. The shared-unit Writer reads it and registers 5+1. Then a Dispatcher, by direct DML, or an own-unit Writer, through its nested trigger, adds 100. Final value **6, expected 106**. With the list order reversed: 106.
  - **Two merged roll-ups:** two Writers each add their 100 children to the same parent field from the same snapshot. The merge keeps one: **100, expected 200**.
  - **One Writer's own order reversed:** a Writer registers `update(parent, Rollup = 0)` and then `insert(child)`. Inserts run first, the child's roll-up sets the parent to 6, and then the earlier update writes 0.
- **No error is raised** in any case. The result depends on list order and on when the parent was first read.
- **Status (2026-12-02):** partly fixed in the working tree, not committed.
  - The fix: a `toUpdate` on the shared unit now updates a parent the run has already loaded.
  - Rerun with real records: one Writer adding 1 per child for 200 children gives 205 (was 6). Two roll-up Writers on one field give 200 (was 100).
  - Unchanged: writes that run at once after a value is registered (Dispatcher DML, own units) still lose to the shared commit, 6 instead of 106. So does the insert-before-update order inside one Writer. The unit-of-work guide now tells developers to list such handlers first, and says the order inside one Writer is fixed too.

### 9. Upserts never merge

- **Same key:**
  - 200 rows upserting the same summary key, or two Writers upserting one key: `Upsert failed. … DUPLICATE_VALUE, Duplicate external id specified: summary-1: [Key__c]`. The whole save fails and nothing is logged.
  - Summary per parent, 5 parents × 40 children: fails the same way.
- **Docs:** only duplicates by the same Id are mentioned. Duplicate external keys, the main reason to use upsert, are not.
- **`toUpdate` + `toUpsert` of the same record:** two statements and two nested update runs. The update wins in both list orders.
- **Fixed statement order (inserts before updates):** it breaks "archive the old key, insert the new key": `DUPLICATE_VALUE`, where plain Apex doing the same steps in order saves.

### 10. Bypass scope

- **Inside a Writer's action:** a bypass set there and cleared in `finally` has no effect. The shared commit runs after it is cleared, and the bypassed object's handlers still ran.
- **Left set:** it leaks to later chunks of the statement and to later statements. Of 400 rows, only chunk 1 ran handlers, and a later 1-row insert ran none, with no error.
- **After a depth failure:** a bypass that trigger code cleared in `finally`, the documented pattern, stays on. The platform skips `finally` blocks in nested frames 2–16, which is the same cause as the KNOWN flush gap. A later legitimate update was skipped until the caller cleared the bypass.

### 11. One class registered several times shares one recursion budget

- **Setup:** the same Populator class registered five times with different constructor arguments, in one context.
- **On the first save:**
  - Without a guard, the 4th and 5th instances each log a recursion error.
  - With a RecursionGuard of 3, they are skipped: the trail reads `A;B;C;` instead of `A;B;C;D;E;`.
- **Docs:** "Two instances of one class share one count" is documented, but this consequence is not. A generic, configurable handler cannot be registered more than 3 times per context.
- **Same effect, KNOWN #12:** two inner classes with the same short name in different outer classes. With a guard of 1, the second is skipped on the first update.

### 12. Heap kept for the whole transaction

- **Shared unit's results:** `identifier('triggerUow')` makes DML Lib keep every committed record in a static map for the rest of the transaction, including the Writer's own SObject instances.
  - 88 B per updated row, 136 B per inserted Task, 187 B per cascade row, plus the field values.
  - 1,000 rows with 6 KB of text still held **6.1 MB** after the statement.
  - The map survives `Database.rollback`.
  - The identifier only serves test mocking; leaving it out outside tests would remove the cost.
- **Recursion counts:** 20–21 B per handler × qualifying record, so 6 MB is about 300,000 entries. CPU runs out first.
- **A Logger that buffers like the documented one:** about 4.2 KB per error (all chunk Ids plus the stack trace). That is 4.25 MB per 1,000 errors, and 11 MB for a 200-record self-loop to the depth limit, all of which is never flushed.

### 13. Library overhead per handler and record

| Role and context | Library, µs per handler per record | Hand-written |
|---|---|---|
| Populator, before insert | ~105 | ~20 |
| Populator, before update | ~155 | ~23 |
| Validator, before insert / before update | 40–52 / 33 | 7 / 4 |
| Dispatcher, after insert / after update | 27–32 / 62–78 | 9–12 |
| Writer predicate only, after insert / after update | 66 / 137–177 | 9–12 |

- **Where the time goes:**
  - `TriggerRecord.get`, `put` and `isNotNull` cost 19–25 µs each.
  - `attachTo` costs 11.5 µs per record for every handler, even without a RelatedQuery.
  - Update-context bookkeeping costs 35–45 µs per qualifying record (3 × `getId()`, 2 map gets, 1 put), plus an `isDepthReached` check on every record.
- **What it means for planning:**
  - About 470 insert Populators or 320 update Populators fit one 200-row chunk.
  - A 10-handler mix takes 1.37–1.47 ms per row against 0.56 hand-written, so about 6,500 rows fit one statement; hand-written fits 10,000.
  - Cascades use 1.8–2.9× the CPU of the same cascade hand-written.
  - A fan-out-2 cascade reached the 10,000 DML-row limit with the library at 9.2–9.6 s of CPU, against 3.3–4.0 s hand-written. With any extra work, CPU becomes the first limit for the library.
  - Query budget: at most ⌊98 / chunks⌋ RelatedQuery handlers per context. That is 98 for 200 rows and 19 for 1,000 rows, as documented.

---

## What held up

- **No trigger levels added.** A cascade 15 levels deep saves; the 16th level fails exactly as without the library. The 5-object chain Account → Contact → Opportunity → Case → Task for 200 Accounts: 1,000 rows, 5 DML statements, 1 SOQL query, 1.78 s, no errors.
- **Correct results at scale.** Counters were exact, the last Writer always won a merge, and a parent's roll-up was right in every bulk load.
- **Query cost matched the docs.** 100 ParentQuery readers on one lookup cost 1 query per chunk.
- **Big statements finished.** Deleting 10,000 rows ran in one before-delete run with 5 Validators: 4.6–4.8 s, against 3.2 s hand-written.
- **Validators at scale worked.** 100 Validators × 200 rows, one rule per row: 1.0 s, each row with its own message.
- **Partial-save retries.** The rolled-back attempt's Queueable was discarded and 1 job ran. Its event went out, as the docs say.
- **No false guard alarms.** The SOQL and DML guards fired in no scenario that didn't query or write.
- **`handler.toString()` stayed cheap.** It cost at most 1 ms, even with large handler state.

## KNOWN items seen again

- `flush()` never runs again after a depth failure. Later in the same transaction the buffer grew from 1 to 27 errors that were never flushed.
- A failed shared commit is not logged and names no handler. It showed 12 stack frames, all in `DML` or `TriggerOrchestrator`, and an empty `getDmlFieldNames`.
- The depth-failure message is 1.6–4.1 KB long and names the failing handler and level only in the innermost cause.
- Own units commit before the shared unit. In the two-Writer test the shared value won in both list orders.
- Counts from a rolled-back save mute later updates.
- A partial save runs Dispatchers twice. Its Publish Immediately events go out twice.

## Not covered

- Heap failures: the scratch orgs did not enforce the heap limit.
- Asynchronous limits (60 s CPU, 12 MB heap).
- The btcdev namespaced package.
- Before-save Flow errors combined with Validators: inferred from the code only.

The three scratch orgs `tl-stress-1`, `tl-stress-2` and `tl-stress-3` expire on 2026-12-03. Their raw logs stay in this session's scratchpad until then.

## Rerun on 2026-12-03

Code under test: commit 8e19e3a. It adds the validator fix, the one-record recursion errors, DML Lib v4.2.0, the loaded-parent refresh and the platform-event fix from PR #38.

The same three orgs and harness were used, with 65 scenarios rerun.

- **Library tests:** 1,342 of 1,342 pass in a check-only deploy, DML_Test and SOQL_Test included.
- **Noise:** CPU varies by ±20–30% between runs, as before.

### Fixed or improved

| Scenario | 2026-12-02 | 2026-12-03 |
|---|---|---|
| 200-row partial save, 1 row breaks 2 rules (insert, update, delete) | 0 saved, TriggerLibException | 199 saved; the bad row gets its message |
| Legacy trigger error plus a library Validator on the same key | 0 of 200 saved | 199 saved |
| 4th update of 200 rows, 5 unguarded Dispatchers (1,000 recursion errors) | 2.4 s | 0.27 s |
| 4th update of 200 rows, 20 unguarded Dispatchers (4,000 recursion errors) | 9.2 s | 0.71 s |
| Self-updating Writer, 200 records, to depth 16 (2,600 errors) | 11.7 s | 5.6 s, clean depth error |
| Two self-updating Writers, 200 records, counting Logger | died with `UNKNOWN_EXCEPTION`, nothing logged | 9.6 s, clean depth error, 5,200 errors logged |
| 2,000 merged `toUpdate` calls into one Id | 779–1,127 ms | 281–318 ms |
| 500 merges into one Account | 359 ms | 75 ms |
| 100 Writers × 200 rows updating one parent | 9.4–10.6 s | 5.3–5.4 s |
| 150 Writers × 200 rows updating one parent | over the CPU limit | 6.9 s |
| 100 ContinueOnError Writers, 200 rows | 13.3 s, 101 DML | 7.4 s, 101 DML (by design) |
| 1,000 rows, 100 throwing ContinueOnError Writers, buffering Logger | over the CPU limit | 10.2 s |
| One Writer adds 1 to the parent for each of 200 children | 6 | 205 |
| Two roll-up Writers on one parent field | 100 | 200 |

### Unchanged

- **Recursion counts in bulk loads (issue 4, still open).** In the unsorted 2,000-child load, RecursionGuard 3 still acts on 600 of 2,000 parent changes. CPU is 6.2 s against 7.2 s before.
- **Handler overhead.** 200 insert Populators cost 4.2 s against 0.7 s hand-written. A 10-handler update of 10,000 rows still exceeds the CPU limit. A fan-out cascade at the DML-row limit costs 8.8 s, against 4.1 s hand-written.
- **Inserts through the unit of work.** These barely moved: 20 Task Writers on 200 rows take 8.5 s, against 8.7 s before. The platform's own insert cost dominates.
- **Heap.** The `triggerUow` store still keeps every committed row (187 B per cascade row, 4,000 rows held after a 4,000-row update), and recursion entries are still 20 B.
- **Upserts.** Duplicate external keys still fail the save with `Duplicate external id specified`. That includes the summary-per-parent case, and the key rotation still fails with `DUPLICATE_VALUE`.
- **Lost updates from writes that run at once.** A Dispatcher's or an own unit's write after a registered value still loses to the shared commit: 6 instead of 106, as documented now.
- **Other design points.** Several instances of one class share a recursion budget, and so do inner classes with the same name. A failed shared commit is not attributed. A bypass set inside a Writer has no effect. A ContinueOnError Validator lets invalid rows through.
- **A buffering Logger with stack traces.** In the two-Writer loop above it still reaches the CPU limit. Part of that is the harness Logger's own cost (it samples `Limits.getHeapSize()` on every call), so this is not a library number.

### New finding

- **What happens:** with `combineOnDuplicate()`, a second registration of the same Id that carries a relationship value fails at registration. An example is `new Contact(Id = id, Account = new Account(ExternalId__c = 'x'))`. The error is `System.SObjectException: Invalid field Account for Contact`.
- **Cause:** v4.2.0 copies every populated key with `SObject.put`, and `put` doesn't accept relationship names. v4.1.1 filtered those keys out, which silently dropped the relationship instead.
- **The same pattern in Trigger Lib:** `copyLoadedFields` also calls `put` for every key the loaded parent holds. It would throw the same way when the parent was loaded with that relationship's fields (a grandparent declared through it) and a registered update sets the relationship. That case was inferred from the code and the proven `put` behaviour, not run.
- **Fix:** `putSObject` for `SObject` values. Probe: `group-c-semantics/scripts/r0-relationship-values.apex`.

### Not rerun

- Partial-save commits.
- Async Dispatchers (docs-only change).
- Flush re-entry (won't fix).
- Platform-event triggers.
