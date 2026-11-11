CREATE TABLE IF NOT EXISTS "STG_Batch_Log" (
    "batch_id"      INTEGER NOT NULL UNIQUE,
    "started_at"    TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "status"        TEXT NOT NULL DEFAULT 'running',
    "finished_at"   TEXT,
    PRIMARY KEY ("batch_id" AUTOINCREMENT) ON CONFLICT ABORT,
    CHECK ("status" IN ('running', 'done', 'failed'))
) STRICT;
CREATE TABLE IF NOT EXISTS "STG_Batch_Step" (
    "batch_id"      INTEGER NOT NULL REFERENCES "STG_Batch_Log"("batch_id"),
    "step_name"     TEXT NOT NULL,
    "status"        TEXT NOT NULL,
    "source"        TEXT NOT NULL,
    "started_at"    TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "finished_at"   TEXT,
    PRIMARY KEY ("batch_id", "step_name")
) STRICT;


