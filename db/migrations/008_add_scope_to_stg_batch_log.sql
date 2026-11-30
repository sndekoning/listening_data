ALTER TABLE main.STG_Batch_Log ADD COLUMN run_scope TEXT CHECK(run_scope IN ('full', 'partial'));
