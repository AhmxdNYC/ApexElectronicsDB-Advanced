# Apex Electronics — Advanced SQL (Final Assignment)

Advanced SQL for the Apex Electronics retail database: functions, a view, a
stored procedure, a trigger + audit table, a transaction, and an index.
Builds on the schema from the earlier
[ApexElectronicsDB](https://github.com/AhmxdNYC/ApexElectronicsDB) work.

**Platform: PostgreSQL 16** — required because the assignment needs stored
procedures and triggers, which SQLite (used earlier) doesn't support.

## Files
- **apex_advanced_submission.txt** — the submission: every query/object with
  comments, the actual executed results, and the performance/design rationale.
- **apex_advanced.sql** — the runnable advanced script.
- **setup.sql** — schema + seed (run first).

## Run it
```bash
createdb apex_final_test
psql -d apex_final_test -f setup.sql
psql -d apex_final_test -f apex_advanced.sql
```
Everything runs clean; the single expected error in Part 2.4 is the
intentional foreign-key violation that demonstrates the transaction rolling
back (all-or-nothing).

## Covers
- **Part 1 — functions:** aggregate (`SUM`), string (`UPPER`/`INITCAP`/
  `CONCAT`/`LENGTH`), date/time (`EXTRACT`/`TO_CHAR`), math (`ROUND`),
  conversion (`CAST`/`TO_CHAR`).
- **Part 2 — objects:** `VIEW` (top 5 sellers), stored `PROCEDURE`
  (`get_product_sales`), `TRIGGER` + audit table + `CHECK` rule,
  `TRANSACTION` with rollback, and an `INDEX` with justification.
