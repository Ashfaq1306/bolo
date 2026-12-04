#!/usr/bin/env python3
"""Device-test helper (docs/18 § 18.6, test E2). NOT for real user data.

Makes a copy of a schema-1 Bolo database (pulled from a DISPOSABLE v1.3.0
test install) that looks exactly like an upgrade to schema 4 that was cut
short after its second statement: the `notes` table and its index exist,
`user_version` is still 1. v1.4.0 can never open such a file; v1.4.1 must.

    python3 scripts/make_interrupted_db.py v1.sqlite stuck.sqlite

The input file is only read; the output must not exist yet.
"""
import shutil
import sqlite3
import sys
from pathlib import Path

# Exactly what Bolo's onUpgrade runs first for `from < 2` (SQL as a fresh
# install creates it; checked against app/lib/data/bolo_database.dart).
PARTIAL = [
    'CREATE TABLE IF NOT EXISTS "notes" ("id" TEXT NOT NULL, "owner_scope" TEXT NOT NULL, '
    '"created_at" INTEGER NOT NULL, "updated_at" INTEGER NOT NULL, "deleted_at" INTEGER NULL, '
    '"rev" INTEGER NOT NULL DEFAULT 1, "last_device_id" TEXT NOT NULL, '
    '"sync_state" TEXT NOT NULL DEFAULT \'local\', "server_updated_at" INTEGER NULL, '
    '"origin" TEXT NOT NULL DEFAULT \'local\', "schema_version" INTEGER NOT NULL DEFAULT 1, '
    '"body" TEXT NOT NULL, "pinned" INTEGER NOT NULL DEFAULT 0 CHECK ("pinned" IN (0, 1)), '
    'PRIMARY KEY ("id"))',
    'CREATE INDEX notes_owner_updated ON notes (owner_scope, deleted_at, updated_at)',
]


def main() -> int:
    if len(sys.argv) != 3:
        print(__doc__)
        return 2
    src, dst = Path(sys.argv[1]), Path(sys.argv[2])
    if dst.exists():
        print(f"{dst} already exists; refusing to overwrite it.")
        return 1
    shutil.copyfile(src, dst)
    con = sqlite3.connect(dst)
    try:
        version = con.execute("PRAGMA user_version").fetchone()[0]
        if version != 1:
            print(f"Expected a schema-1 database (v1.3.0), got user_version {version}.")
            dst.unlink()
            return 1
        counts = {t: con.execute(f'SELECT COUNT(*) FROM "{t}"').fetchone()[0]
                  for t in ("reminders", "tasks", "expenses", "ledger_entries")}
        for statement in PARTIAL:
            con.execute(statement)
        con.commit()
        assert con.execute("PRAGMA user_version").fetchone()[0] == 1
    finally:
        con.close()
    print(f"Wrote {dst}: interrupted 1 -> 4 upgrade. Records (must all survive): {counts}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
