-- No new batch if open batch exists
CREATE TRIGGER trg_batch_log_no_open_predecessor
    BEFORE INSERT ON main.STG_Batch_Log
    WHEN EXISTS (
        SELECT 1 FROM main.STG_Batch_Log
                 WHERE status = 'running'
    )
    BEGIN
        SELECT RAISE(ABORT, 'Cannot open new batch. Previous batch not closed');
    END;

-- No new batch step if previous step is not closed
CREATE TRIGGER trg_batch_step_no_open_predecessor
    BEFORE INSERT ON main.STG_Batch_step
    WHEN EXISTS (
        SELECT 1 FROM main.STG_Batch_step
                 WHERE status IN ('running')
    )
    BEGIN
        SELECT RAISE(ABORT, 'Cannot open new step. Previous step not closed');
    END;

-- No step may be written for a batch that is already closed.
CREATE TRIGGER trg_step_requires_open_batch
BEFORE INSERT ON main.STG_Batch_step
WHEN (SELECT status FROM main.Stg_Batch_Log WHERE batch_id = NEW.batch_id) NOT IN ('running')
BEGIN
    SELECT RAISE(ABORT, 'Cannot record a step: batch is not running.');
END;

-- A batch may not be closed while any of its steps are still running.
CREATE TRIGGER trg_close_requires_finished_steps
BEFORE UPDATE OF status ON main.STG_Batch_Log
WHEN NEW.status IN ('completed', 'failed')
     AND EXISTS (SELECT 1 FROM stg_batch_step
                 WHERE batch_id = NEW.batch_id AND status = 'running')
BEGIN
    SELECT RAISE(ABORT, 'Cannot close batch: a step is still running.');
END;