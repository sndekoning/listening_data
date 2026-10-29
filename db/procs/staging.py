import sqlite3
def sp_insert_account_inferences(
    conn: sqlite3.Connection, 
    json_raw: str, 
    meta_source: str, 
    meta_batch_id: int
) -> None:
    sql = """
        INSERT INTO STG_Account_Inferences (
            json_raw, META_SOURCE, META_BATCH_ID, META_INGESTED_AT
            ) VALUES (?, ?, ?, DATETIME('now'))
        """
    conn.execute(sql, (json_raw, meta_source, meta_batch_id))
    
def sp_insert_account_marquee(    
    conn: sqlite3.Connection, 
    json_raw: str, 
    meta_source: str, 
    meta_batch_id: int
) -> None:
    pass

def sp_insert_account_playlist1(
    conn: sqlite3.Connection, 
    json_raw: str, 
    meta_source: str, 
    meta_batch_id: int
) -> None:
    pass

def sp_insert_streaming_history_audio(
    conn: sqlite3.Connection, 
    json_raw: str, 
    meta_source: str, 
    meta_batch_id: int
) -> None:
    pass