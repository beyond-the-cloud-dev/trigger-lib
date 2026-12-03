# Stress test harness (2026-12-02)

These are the projects behind `reports/Trigger Lib stress test.md`. Each folder is an SFDX project without its `lib/` folder:

- `base`: the shared harness and the lead's probes. `scripts/c01-validators.apex` covers the validator bug, `scripts/l03-flush-reentry.apex` the flush re-entry, and `lead/` with `scripts/l01-setup.apex` and `l02-async.apex` the async Dispatcher limit.
- `group-a-volume`: volume, overhead and heap (`scripts/a/`).
- `group-b-cascades`: cascades and recursion (`scripts/b*`).
- `group-c-semantics`: validators, unit of work, bypasses and partial saves (`scripts/c*`).

`HARNESS.md` in each folder explains the objects, the registry, the handler families and the Logger. The base harness is extended by each group's own classes.

To run a group again:

1. Copy the library into the project: `rsync -a --exclude '*Test.cls*' --exclude '*_Test.cls*' <repo>/force-app/ <folder>/lib/`.
2. Create a scratch org: `sf org create scratch --definition-file config/scratch-def.json --duration-days 1 --alias <alias> --target-dev-hub sprofs05 --no-namespace`.
3. Deploy: `sf project deploy start --source-dir lib --source-dir harness --target-org <alias> --test-level NoTestRun --wait 30`.
4. Assign the permission set: `sf org assign permset --name Stress_Access --target-org <alias>`.
5. Run a script: `./run.sh <alias> scripts/<script>.apex`.

Some scripts need setup data that other scripts commit first, for example `a3-setup.apex` and `l01-setup.apex`.
