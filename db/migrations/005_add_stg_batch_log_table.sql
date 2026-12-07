CREATE TABLE IF NOT EXISTS "STG_Batch_Log" (
    "batch_id"      INTEGER NOT NULL UNIQUE,
    "started_at"    TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "status"        TEXT NOT NULL DEFAULT 'running',
    "finished_at"   TEXT,
    PRIMARY KEY ("batch_id" AUTOINCREMENT) ON CONFLICT ABORT
) STRICT;
CREATE TABLE IF NOT EXISTS "STG_Batch_Step" (
    "step_id"       INTEGER PRIMARY KEY AUTOINCREMENT,
    "batch_id"      INTEGER NOT NULL REFERENCES "STG_Batch_Log"("batch_id"),
    "step_name"     TEXT NOT NULL,
    "attempt_no"    INT NOT NULL DEFAULT 1,
    "status"        TEXT NOT NULL,
    "source"        TEXT NOT NULL,
    "started_at"    TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "finished_at"   TEXT,
    UNIQUE ("batch_id", "step_name", "attempt_no")
) STRICT;

CREATE INDEX idx_stg_batch_step_lookup ON "STG_Batch_Step" ("batch_id", "step_name")
