# Features

### STG_Batch_Log/Step rework
Split status and error message in separate columns

### Workaround full reinserts json_raw in STG_...
Add the file-level checksum skip as a small enhancement to the ingest script (it can even be step one of this work, being independent of the DWH).
Only if record-level duplication still remains a problem after file-level skipping — for example, overlapping exports that are not byte-identical — retrofit the record-level checksum via the migration-plus-proc-change above.
