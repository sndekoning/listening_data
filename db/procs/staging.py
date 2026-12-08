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
    'sp_unpack_streaming_history_audio',
]


def sp_insert_account_inferences(
        conn: sqlite3.Connection,
        json_raw: str,
        meta_source: str,
        meta_batch_id: int
) -> None:
    params = {
        "json_raw": json_raw,
        "meta_source": meta_source,
        "meta_batch_id": meta_batch_id
    }
    sql = """
          INSERT INTO main.STG_Account_Inferences (json_raw, META_SOURCE, META_BATCH_ID, META_INGESTED_AT) \
          VALUES (:json_raw, :meta_source, :meta_batch_id, CURRENT_TIMESTAMP) \
          """
    conn.execute(sql, params)


def sp_insert_account_marquee(
        conn: sqlite3.Connection,
        json_raw: str,
        meta_source: str,
        meta_batch_id: int
) -> None:
    params = {
        "json_raw": json_raw,
        "meta_source": meta_source,
        "meta_batch_id": meta_batch_id
    }
    sql = """
          INSERT INTO main.STG_Account_Marquee (json_raw, META_SOURCE, META_BATCH_ID, META_INGESTED_AT) \
          VALUES (:json_raw, :meta_source, :meta_batch_id, CURRENT_TIMESTAMP) \
          """
    conn.execute(sql, params)


def sp_insert_account_playlist1(
        conn: sqlite3.Connection,
        json_raw: str,
        meta_source: str,
        meta_batch_id: int
) -> None:
    params = {
        "json_raw": json_raw,
        "meta_source": meta_source,
        "meta_batch_id": meta_batch_id
    }
    sql = """
          INSERT INTO main.STG_Account_Playlist1 (json_raw, META_SOURCE, META_BATCH_ID, META_INGESTED_AT) \
          VALUES (:json_raw, :meta_source, :meta_batch_id, CURRENT_TIMESTAMP) \
          """
    conn.execute(sql, params)


def sp_insert_account_playlist_tracks(
        conn: sqlite3.Connection,
        meta_batch_id: int
) -> None:
    params = {
        "meta_batch_id": meta_batch_id
    }
    sql = """
          INSERT INTO main.STG_Account_Playlist_Tracks (name, json_raw, META_BATCH_ID, META_SOURCE, META_INGESTED_AT)
          SELECT name
               , value
               , :meta_batch_id
               , META_SOURCE
               , CURRENT_TIMESTAMP
          FROM
              main.STG_Account_Playlist1, json_tree(json_raw -> '$.items')
          WHERE
              key GLOB '[0-9]*'
    """
    conn.execute(sql, params)


def sp_insert_streaming_history_audio(
        conn: sqlite3.Connection,
        json_raw: str,
        meta_source: str,
        meta_batch_id: int
) -> None:
    params = {
        "json_raw": json_raw,
        "meta_source": meta_source,
        "meta_batch_id": meta_batch_id
    }
    sql = """
          INSERT INTO main.STG_Streaming_History_Audio (json_raw, META_SOURCE, META_BATCH_ID, META_INGESTED_AT) \
          VALUES (:json_raw, :meta_source, :meta_batch_id, CURRENT_TIMESTAMP) \
          """
    conn.execute(sql, params)


def sp_unpack_account_inferences(
        conn: sqlite3.Connection,
        meta_batch_id: int
) -> None:
    params = {
        "meta_batch_id": meta_batch_id
    }
    sql = """
          UPDATE main.STG_Account_Inferences
          SET inferences = replace(json_raw, '"', '')
          WHERE META_BATCH_ID = :meta_batch_id \
          """
    conn.execute(sql, params)


def sp_unpack_account_marquee(
        conn: sqlite3.Connection,
        meta_batch_id: int
) -> None:
    params = {
        "meta_batch_id": meta_batch_id
    }
    sql = """
          UPDATE main.STG_Account_Marquee
          SET artistName = json_raw ->> '$.artistName'
            , segment    = json_raw ->> '$.segment'
          WHERE META_BATCH_ID = :meta_batch_id \
          """
    conn.execute(sql, params)


def sp_unpack_account_playlist1(
        conn: sqlite3.Connection,
        meta_batch_id: int
) -> None:
    params = {
        "meta_batch_id": meta_batch_id
    }
    sql = """
          UPDATE main.STG_Account_Playlist1
          SET name = json_raw ->> '$.name'
            , lastModifiedDate    = json_raw ->> '$.segment'
            , collaborators     = json_raw ->> '$.collaborators'
            , numberOfFollowers = json_raw ->> '$.numberOfFollowers'
            , description     = json_raw ->> '$.description'
          WHERE META_BATCH_ID = :meta_batch_id \
          """
    conn.execute(sql, params)


def sp_unpack_account_playlist_tracks(
        conn: sqlite3.Connection,
        meta_batch_id: int
) -> None:
    params = {
        "meta_batch_id": meta_batch_id
    }
    sql = """
        UPDATE STG_Account_Playlist_Tracks
        SET addedDate = json_raw ->> '$.addedDate'
            , track_trackName = json_raw ->> '$.trackName'
            , track_artistName = json_raw ->> '$.track.artistName'
            , track_albumName = json_raw ->> '$.track.albumName'
            , track_trackUri = json_raw ->> '$.track.trackUri'
        WHERE META_BATCH_ID = :meta_batch_id \
        """
    conn.execute(sql, params)


def sp_unpack_streaming_history_audio(
        conn: sqlite3.Connection,
        meta_batch_id: int
) -> None:
    params = {
        "meta_batch_id": meta_batch_id
    }
    sql = '''
        UPDATE STG_Streaming_History_Audio
        SET
            audiobook_chapter_title = json_raw ->> '$.audiobook_chapter_title'
            , audiobook_chapter_uri = json_raw ->> '$.audiobook_chapter_uri'
            , audiobook_title = json_raw ->> '$.audiobook_title'
            , audiobook_uri = json_raw ->> '$.audiobook_uri'
            , conn_country = json_raw ->> '$.conn_country'
            , episode_name = json_raw ->> '$.episode_name'
            , episode_show_name = json_raw ->> '$.episode_show_name'
            , incognito_mode = json_raw ->> '$.incognito_mode'
            , ip_addr = json_raw ->> '$.ip_addr'
            , master_metadata_album_album_name = json_raw ->> '$.master_metadata_album_album_name'
            , master_metadata_album_artist_name = json_raw ->> '$.master_metadata_album_artist_name'
            , master_metadata_track_name = json_raw ->> '$.master_metadata_track_name'
            , ms_played = json_raw ->> '$.ms_played'
            , offline = json_raw ->> '$.offline'
            , offline_timestamp = json_raw ->> '$.offline_timestamp'
            , platform = json_raw ->> '$.platform'
            , reason_end = json_raw ->> '$.reason_end'
            , reason_start = json_raw ->> '$.reason_start'
            , shuffle = json_raw ->> '$.shuffle'
            , skipped = json_raw ->> '$.skipped'
            , spotify_episode_uri = json_raw ->> '$.spotify_episode_uri'
            , spotify_track_uri = json_raw ->> '$.spotify_track_uri'
            , ts = DATETIME(json_raw ->> '$.ts')
        WHERE
            META_BATCH_ID = :meta_batch_id \
    '''
    conn.execute(sql, params)
