import sqlite3

__all__ = [
    'sp_insert_account_inferences',
    'sp_insert_account_marquee',
    'sp_insert_account_playlist1',
    'sp_insert_account_playlist_tracks',
    'sp_insert_streaming_history_audio',
    'sp_unpack_account_inferences',
    'sp_unpack_account_marquee',
    'sp_unpack_account_playlist1',
    'sp_unpack_account_playlist_tracks',
]

def sp_insert_account_inferences(
        conn: sqlite3.Connection,
        json_raw: str,
        meta_source: str,
        meta_batch_id: int
) -> None:
    sql = """
          INSERT INTO main.STG_Account_Inferences (json_raw, META_SOURCE, META_BATCH_ID, META_INGESTED_AT) \
          VALUES (?, ?, ?, DATETIME('now')) \
          """
    conn.execute(sql, (json_raw, meta_source, meta_batch_id))


def sp_insert_account_marquee(
        conn: sqlite3.Connection,
        json_raw: str,
        meta_source: str,
        meta_batch_id: int
) -> None:
    sql = """
          INSERT INTO main.STG_Account_Marquee (json_raw, META_SOURCE, META_BATCH_ID, META_INGESTED_AT) \
          VALUES (?, ?, ?, DATETIME('now')) \
          """
    conn.execute(sql, (json_raw, meta_source, meta_batch_id))


def sp_insert_account_playlist1(
        conn: sqlite3.Connection,
        json_raw: str,
        meta_source: str,
        meta_batch_id: int
) -> None:
    sql = """
          INSERT INTO main.STG_Account_Playlist1 (json_raw, META_SOURCE, META_BATCH_ID, META_INGESTED_AT) \
          VALUES (?, ?, ?, DATETIME('now')) \
          """
    conn.execute(sql, (json_raw, meta_source, meta_batch_id))

def sp_insert_account_playlist_tracks(
        conn: sqlite3.Connection,
        meta_batch_id: int
        ) -> None:
    sql = """"
          INSERT INTO main.STG_Account_Playlist_Tracks (name, json_raw, META_BATCH_ID, META_SOURCE, META_INGESTED_AT)
          SELECT name
               , value
               , ?
               , META_SOURCE
               , DATETIME('now')
          FROM
              main.STG_Account_Playlist1, json_tree(json_raw -> '$.items')
          WHERE
              key = 'track'")
    """
    conn.execute(sql, [meta_batch_id])

def sp_insert_streaming_history_audio(
        conn: sqlite3.Connection,
        json_raw: str,
        meta_source: str,
        meta_batch_id: int
) -> None:
    sql = """
          INSERT INTO main.STG_Streaming_History_Audio (json_raw, META_SOURCE, META_BATCH_ID, META_INGESTED_AT) \
          VALUES (?, ?, ?, DATETIME('now')) \
          """
    conn.execute(sql, (json_raw, meta_source, meta_batch_id))


def sp_unpack_account_inferences(
        conn: sqlite3.Connection,
        meta_batch_id: int
) -> None:
    sql = """
          UPDATE main.STG_Account_Inferences
          SET inferences = replace(json_raw, '"', '')
          WHERE META_BATCH_ID = ? \
          """
    conn.execute(sql, [meta_batch_id])


def sp_unpack_account_marquee(
        conn: sqlite3.Connection,
        meta_batch_id: int
) -> None:
    sql = """
          UPDATE main.STG_Account_Marquee
          SET artistName = json_raw ->> '$.artistName'
            , segment    = json_raw ->> '$.segment'
          WHERE META_BATCH_ID = ? \
          """
    conn.execute(sql, [meta_batch_id])

def sp_unpack_account_playlist1(
        conn: sqlite3.Connection,
        meta_batch_id: int
) -> None:
    sql = """
          UPDATE main.STG_Account_Playlist1
          SET name = json_raw ->> '$.name'
            , lastModifiedDate    = json_raw ->> '$.segment'
            , collaborators     = json_raw ->> '$.collaborators'
            , numberOfFollowers = json_raw ->> '$.numberOfFollowers'
            , description     = json_raw ->> '$.description'
          WHERE META_BATCH_ID = ? \
          """
    conn.execute(sql, [meta_batch_id])

def sp_unpack_account_playlist_tracks(
        conn: sqlite3.Connection,
        meta_batch_id: int
) -> None:
    sql = """
    UPDATE main.STG_Account_Playlist_Tracks
    SET 
    
    
"""