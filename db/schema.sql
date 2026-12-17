
    -- GENERATED FILE: output of generate_schema.py from migrations/*.sql.
    -- Do not run directly; migrations are the source of truth.
    --------------------------------------------------------------------- 
    BEGIN TRANSACTION;
CREATE TABLE "BRIDGE_Content_Playlist" ( -- Repoint to version DIM_Content on ETL
	"content_id"	INTEGER NOT NULL,
    "playlist_id"	INTEGER NOT NULL,
	PRIMARY KEY("content_id", "playlist_id") ON CONFLICT ABORT,
    CONSTRAINT "fk_bridge_content_playlist_dim_content" FOREIGN KEY("content_id") REFERENCES "DIM_Content"("id"),
    CONSTRAINT "fk_bridge_content_playlist_dim_playlist" FOREIGN KEY("playlist_id") REFERENCES "DIM_Playlist"("id")
) STRICT;
CREATE TABLE "BRIDGE_Song_Tag" ( -- Repoint to version DIM_Song on ETL
	"song_id"	INTEGER NOT NULL,
    "tag_id"	INTEGER NOT NULL,
	PRIMARY KEY("song_id", "tag_id") ON CONFLICT ABORT,
    CONSTRAINT "fk_bridge_song_tag_dim_song" FOREIGN KEY("song_id") REFERENCES "DIM_Song"("id"),
    CONSTRAINT "fk_bridge_song_tag_dim_tag" FOREIGN KEY("tag_id") REFERENCES "DIM_Tag"("id")
) STRICT;
CREATE TABLE "DIM_Artist" ( -- SCD Type 2, select attributes will be updated on the record.
	"id"	INTEGER NOT NULL UNIQUE,
	"spotify_artist_uri"	TEXT NOT NULL DEFAULT 'unknown',
	"mbid"	TEXT, -- MusicBrainz ID
	"similar_artists"	TEXT, -- Updated
	"bio_summary"	TEXT, -- Updated
    "created_at" TEXT NOT NULL,
    "updated_at" TEXT NOT NULL,
    "valid_from" TEXT NOT NULL,
    "valid_to" TEXT NOT NULL DEFAULT '9999-12-31 23:59:59',
    "is_current" INTEGER NOT NULL,
	PRIMARY KEY("id") ON CONFLICT ABORT, -- Inherits from DIM_Creator
    CONSTRAINT "fk_dim_artist_dim_creator" FOREIGN KEY("id") REFERENCES "DIM_Creator"("id"),
    CHECK ("is_current" IN (0,1)),
    CHECK(("is_current" = 1) = ("valid_to" = '9999-12-31 23:59:59')),
    CHECK("valid_from" < "valid_to")
) STRICT;
CREATE TABLE "DIM_Audiobook" ( -- SCD Type 2, Grain is chapter, book attributes will be flattened on this table
	"id"	INTEGER NOT NULL UNIQUE,
    "spotify_book_uri" TEXT NOT NULL DEFAULT 'unknown', 
	"book_title"	TEXT NOT NULL,
    "created_at" TEXT NOT NULL,
    "updated_at" TEXT NOT NULL,    
    "valid_from" TEXT NOT NULL,
    "valid_to" TEXT NOT NULL DEFAULT '9999-12-31 23:59:59',
    "is_current" INTEGER NOT NULL,
	PRIMARY KEY("id") ON CONFLICT ABORT, -- Inherits from DIM_Content
    CONSTRAINT "fk_dim_audiobook_dim_content" FOREIGN KEY("id") REFERENCES "DIM_Content"("id"),
    CHECK ("is_current" IN (0,1)),
    CHECK(("is_current" = 1) = ("valid_to" = '9999-12-31 23:59:59')),
    CHECK("valid_from" < "valid_to")
) STRICT;
CREATE TABLE "DIM_Author" ( -- SCD Type 2, select attributes will be updated on the record.
	"id"	INTEGER NOT NULL UNIQUE,
	"spotify_author_uri"	TEXT,
    "created_at" TEXT NOT NULL,
    "updated_at" TEXT NOT NULL,
    "valid_from" TEXT NOT NULL,
    "valid_to" TEXT NOT NULL DEFAULT '9999-12-31 23:59:59',
    "is_current" INTEGER NOT NULL,
	PRIMARY KEY("id") ON CONFLICT ABORT, -- Inherits from DIM_Creator
    CONSTRAINT "fk_dim_author_dim_creator" FOREIGN KEY("id") REFERENCES "DIM_Creator"("id"),
    CHECK ("is_current" IN (0,1)),
    CHECK(("is_current" = 1) = ("valid_to" = '9999-12-31 23:59:59')),
    CHECK("valid_from" < "valid_to")
) STRICT;
CREATE TABLE "DIM_Content" ( -- SCD Type 2
	"id"	INTEGER NOT NULL UNIQUE,
    "spotify_content_uri"	TEXT NOT NULL, --track for song, episode for podcast, chapter for audiobook
    "title" TEXT NOT NULL,
    "content_type" TEXT NOT NULL,
    "creator_id" INT NOT NULL,
    "valid_from" TEXT NOT NULL,
    "valid_to" TEXT NOT NULL DEFAULT '9999-12-31 23:59:59',  
    "is_current" INTEGER NOT NULL,
	PRIMARY KEY("id" AUTOINCREMENT) ON CONFLICT ABORT,
    CONSTRAINT "fk_dim_content_dim_creator" FOREIGN KEY("creator_id") REFERENCES "DIM_Creator"("id"),
    CHECK("content_type" IN ('SONG', 'PODCAST', 'AUDIOBOOK')),
    CHECK ("is_current" IN (0,1)),
    CHECK(("is_current" = 1) = ("valid_to" = '9999-12-31 23:59:59')),
    CHECK("valid_from" < "valid_to")
) STRICT;
CREATE TABLE "DIM_Country" ( -- Static dimension
    "code"	TEXT NOT NULL UNIQUE,
	"name"	TEXT NOT NULL,
	"full_name"	TEXT NOT NULL,
	"iso3"	TEXT NOT NULL,
	"number"	TEXT NOT NULL,
	"continent_code"	TEXT NOT NULL,
    "continent_name" TEXT NOT NULL,
    PRIMARY KEY("code") ON CONFLICT ABORT
) STRICT;
CREATE TABLE "DIM_Creator" ( -- SCD Type 2
	"id"	INTEGER NOT NULL UNIQUE,
    "spotify_creator_uri" TEXT,
    "name"  TEXT NOT NULL,
    "creator_type" TEXT NOT NULL,
    "valid_from" TEXT NOT NULL,
    "valid_to" TEXT NOT NULL DEFAULT '9999-12-31 23:59:59',  
    "is_current" INTEGER NOT NULL,
	PRIMARY KEY("id" AUTOINCREMENT) ON CONFLICT ABORT,
    CHECK("creator_type" IN ('ARTIST', 'AUTHOR', 'PODCASTER', 'UNKNOWN')),
    CHECK ("is_current" IN (0,1)),
    CHECK(("is_current" = 1) = ("valid_to" = '9999-12-31 23:59:59')),
    CHECK("valid_from" < "valid_to")
) STRICT;
CREATE TABLE "DIM_Date" (
    "id"	INT NOT NULL UNIQUE, --YYYYMMDD format
    "year"  INT NOT NULL,
    "month" INT NOT NULL,
    "month_name" TEXT NOT NULL,
    "day"   INT NOT NULL,
    "day_of_week" INT NOT NULL,
    "day_of_week_name" TEXT NOT NULL,
    "unix_epoch" INT NOT NULL,
    PRIMARY KEY("id") ON CONFLICT ABORT
) STRICT;
CREATE TABLE "DIM_Playlist" ( -- SCD Type 1. No history of number of followers will be tracked.  I'm not an influencer.
	"id"	INTEGER NOT NULL UNIQUE, -- 0 : "Unknown"
    "spotify_playlist_uri" TEXT UNIQUE, -- URI data is not available in datadump, must be retrieved elsewhere
    "name"	TEXT NOT NULL,
	"date_created"	TEXT,
	"date_last_modified"	TEXT,
	"collaborators"	TEXT,
	"number_of_followers"	INT,
	"description"	TEXT,
    "created_at" TEXT NOT NULL,
    "updated_at" TEXT NOT NULL,
	PRIMARY KEY("id" AUTOINCREMENT) ON CONFLICT ABORT	
) STRICT;
CREATE TABLE "DIM_Podcast" ( -- SCD Type 2, Grain is episode, show attributes will be flattened on this table.
	"id"	INTEGER NOT NULL UNIQUE,
    "spotify_show_uri" TEXT NOT NULL DEFAULT 'unknown', 
    "show_name"  TEXT NOT NULL,
    "created_at" TEXT NOT NULL,
    "updated_at" TEXT NOT NULL,
    "valid_from" TEXT NOT NULL,
    "valid_to" TEXT NOT NULL DEFAULT '9999-12-31 23:59:59',
    "is_current" INTEGER NOT NULL,
	PRIMARY KEY("id") ON CONFLICT ABORT, -- Inherits from DIM_Content
    CONSTRAINT "fk_dim_podcast_dim_content" FOREIGN KEY("id") REFERENCES "DIM_Content"("id"),
    CHECK ("is_current" IN (0,1)),
    CHECK(("is_current" = 1) = ("valid_to" = '9999-12-31 23:59:59')),
    CHECK("valid_from" < "valid_to")
) STRICT;
CREATE TABLE "DIM_Podcaster" ( -- SCD Type 2, select attributes will be updated on the record.
	"id"	INTEGER NOT NULL UNIQUE,
	"spotify_podcaster_uri"	TEXT,
    "created_at" TEXT NOT NULL,
    "updated_at" TEXT NOT NULL,
    "valid_from" TEXT NOT NULL,
    "valid_to" TEXT NOT NULL DEFAULT '9999-12-31 23:59:59',
    "is_current" INTEGER NOT NULL,
	PRIMARY KEY("id") ON CONFLICT ABORT, -- Inherits from DIM_Creator
    CONSTRAINT "fk_dim_podcaster_dim_creator" FOREIGN KEY("id") REFERENCES "DIM_Creator"("id"),
    CHECK ("is_current" IN (0,1)),
    CHECK(("is_current" = 1) = ("valid_to" = '9999-12-31 23:59:59')),
    CHECK("valid_from" < "valid_to")
) STRICT;
CREATE TABLE "DIM_Song" ( -- SCD Type 2
	"id"	INTEGER NOT NULL UNIQUE,
    "spotify_album_uri" TEXT NOT NULL DEFAULT 'unknown',
    "album_name"	TEXT,
	"track_length_ms_approx"	INT,
    "created_at" TEXT NOT NULL,
    "updated_at" TEXT NOT NULL,
    "valid_from" TEXT NOT NULL,
    "valid_to" TEXT NOT NULL DEFAULT '9999-12-31 23:59:59',   
    "is_current" INTEGER NOT NULL,
	PRIMARY KEY("id") ON CONFLICT ABORT, -- Inherits from DIM_Content
    CONSTRAINT "fk_dim_song_dim_content" FOREIGN KEY("id") REFERENCES "DIM_Content"("id"),
    CHECK ("is_current" IN (0,1)),
    CHECK(("is_current" = 1) = ("valid_to" = '9999-12-31 23:59:59')),
    CHECK("valid_from" < "valid_to")
) STRICT;
CREATE TABLE "DIM_Tag" ( -- SCD Type 1
	"id"	INTEGER NOT NULL UNIQUE,
    "name"	TEXT NOT NULL UNIQUE, --  Normalize on load (lowercase, trim) + UNIQUE.
	"type"	TEXT NOT NULL DEFAULT 'TAG',
    "created_at" TEXT NOT NULL,
    "updated_at" TEXT NOT NULL,    
	PRIMARY KEY("id" AUTOINCREMENT) ON CONFLICT ABORT,
    CHECK ("type" IN ('TAG', 'JUNK', 'COUNTRY', 'GENRE', 'SUBGENRE')) -- Perhaps other types to be added e.g. 'MOOD'
) STRICT;
CREATE TABLE "FCT_Streaming_Event" (
	"id"	INTEGER NOT NULL UNIQUE,
	"tk_staging"	INT NOT NULL UNIQUE,
    "ts" TEXT NOT NULL,
    "date_played_id" INT NOT NULL,
    "content_id" INT NOT NULL,
    "playlist_id" INT NOT NULL DEFAULT 0, -- 0 is Unknown playlist
	"platform"	TEXT NOT NULL,
	"ms_played"	INTEGER NOT NULL,
	"conn_country_code"	TEXT,
	"reason_start"	TEXT NOT NULL, -- spotify provides "unknown" placeholder values, needs check on "" empty string
	"reason_end"	TEXT NOT NULL, -- spotify provides "unknown" placeholder values, needs check on "" empty string
	"shuffle"	INT NOT NULL,
	"skipped"	INT NOT NULL,
	"skipped_approx"	INT, -- Logic for audiobooks and podcasts yet to be implemented, will add not null when implemented.
	"offline"	INT,
	"offline_timestamp"	INT,
	"incognito_mode"	INT NOT NULL,
	"content_type"	TEXT NOT NULL,
	PRIMARY KEY("id" AUTOINCREMENT) ON CONFLICT ABORT,
    CONSTRAINT "fk_fct_streaming_event_dim_content" FOREIGN KEY ("content_id") REFERENCES "DIM_Content"("id"),
    CONSTRAINT "fk_fct_streaming_event_dim_country_connected" FOREIGN KEY ("conn_country_code") REFERENCES "DIM_Country"("code"),
    CONSTRAINT "fk_fct_streaming_event_dim_date_played" FOREIGN KEY ("date_played_id") REFERENCES "DIM_Date"("id"),
    CONSTRAINT "fk_fct_streaming_event_dim_playlist" FOREIGN KEY ("playlist_id") REFERENCES "DIM_Playlist"("id"),    
    CHECK("content_type" IN ('SONG', 'PODCAST', 'AUDIOBOOK')), -- DIM_Content is source of truth of types.
    CHECK("shuffle" IN (0, 1)),
    CHECK("skipped" IN (0, 1)),
    CHECK("offline" IN (0, 1)),
    CHECK("incognito_mode" IN (0, 1)),
    CHECK(strftime('%Y-%m-%d %H:%M:%S', "ts") IS NOT NULL)
) STRICT;
CREATE TABLE HIST_Creator_Name_Variant (
    canonical_name TEXT NOT NULL,
    alias_name TEXT NOT NULL,
    first_seen TEXT NOT NULL,
    last_seen TEXT NOT NULL,
    PRIMARY KEY (canonical_name, alias_name)
);
CREATE TABLE MAP_Artist_Name_Alias (
    alias_name TEXT NOT NULL PRIMARY KEY,
    canonical_name TEXT NOT NULL
);
CREATE TABLE MAP_Content_Title_Alias (
    spotify_content_uri TEXT NOT NULL PRIMARY KEY,
    canonical_title TEXT NOT NULL
);
CREATE TABLE "STG_Account_Inferences" ( -- Source is Spotify json dump, data not yet integrated in datamodel
	"id"	INTEGER NOT NULL UNIQUE,
	"inferences"	TEXT,
    "META_INGESTED_AT"   TEXT NOT NULL,   -- ISO-8601 or unix epoch
    "META_SOURCE"        TEXT NOT NULL,   -- file path OR API endpoint/call identifier
    "META_BATCH_ID"      TEXT, "json_raw" TEXT NOT NULL,            -- Load-run identifier for grouping
	PRIMARY KEY("id" AUTOINCREMENT) ON CONFLICT ABORT
) STRICT;
CREATE TABLE "STG_Account_Marquee" ( -- Source is Spotify json dump, data not yet integrated in datamodel
	"id"	INTEGER NOT NULL UNIQUE,
	"artistName"	TEXT,
	"segment"	TEXT,
    "META_INGESTED_AT"   TEXT NOT NULL,   -- ISO-8601 or unix epoch
    "META_SOURCE"        TEXT NOT NULL,   -- file path OR API endpoint/call identifier
    "META_BATCH_ID"      TEXT, "json_raw" TEXT NOT NULL,            -- Load-run identifier for grouping
	PRIMARY KEY("id" AUTOINCREMENT) ON CONFLICT ABORT
) STRICT;
CREATE TABLE "STG_Account_Playlist1" ( -- Source is Spotify json dump
	"id"	INTEGER NOT NULL UNIQUE,
	"name"	TEXT,
	"lastModifiedDate"	TEXT,
	"collaborators"	TEXT,
	"numberOfFollowers"	INTEGER,
	"description"	TEXT,
    "META_INGESTED_AT"   TEXT NOT NULL,   -- ISO-8601 or unix epoch
    "META_SOURCE"        TEXT NOT NULL,   -- file path OR API endpoint/call identifier
    "META_BATCH_ID"      TEXT, "json_raw" TEXT NOT NULL,            -- Load-run identifier for grouping
	PRIMARY KEY("id" AUTOINCREMENT) ON CONFLICT ABORT
) STRICT;
CREATE TABLE "STG_Account_Playlist_Tracks" ( -- Source is Spotify JSON dump
	"id"	INTEGER NOT NULL UNIQUE,
	"addedDate"	TEXT,
	"track_trackName"	TEXT,
	"track_artistName"	TEXT,
	"track_albumName"	TEXT,
	"track_trackUri"	TEXT,
	"localTrack_uri"	TEXT,
	"name"	TEXT, -- Playlist name
    "META_INGESTED_AT"   TEXT NOT NULL,   -- ISO-8601 or unix epoch
    "META_SOURCE"        TEXT NOT NULL,   -- file path OR API endpoint/call identifier
    "META_BATCH_ID"      TEXT, -- Load-run identifier for grouping
    "json_raw" TEXT NOT NULL,
	PRIMARY KEY("id" AUTOINCREMENT) ON CONFLICT ABORT
) STRICT;
CREATE TABLE "STG_Artist_Info_Raw" ( -- Source is lastfm API with artist extracted from stg_streaming_history_audio.master_metadata_album_artist_name
	"id"	INTEGER NOT NULL UNIQUE,
	"artist"	TEXT NOT NULL,
	"last_played"	TEXT NOT NULL,
	"lastfm_json"	TEXT,
	"ts_added"	TEXT DEFAULT CURRENT_TIMESTAMP,
	"ts_updated"	TEXT,
	"retrieval_error"	INTEGER NOT NULL DEFAULT 0,
	"mbid"	TEXT,
	"summary"	TEXT,
	"similar"	TEXT,
	"tags"	TEXT,
    "META_INGESTED_AT"   TEXT NOT NULL,   -- ISO-8601 or unix epoch
    "META_SOURCE"        TEXT NOT NULL,   -- file path OR API endpoint/call identifier
    "META_BATCH_ID"      TEXT,            -- Load-run identifier for grouping
	PRIMARY KEY("id" AUTOINCREMENT) ON CONFLICT ABORT
) STRICT;
CREATE TABLE "STG_Batch_Log" (
    "batch_id"      INTEGER NOT NULL UNIQUE,
    "started_at"    TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "status"        TEXT NOT NULL DEFAULT 'running',
    "finished_at"   TEXT, run_scope TEXT CHECK(run_scope IN ('full', 'partial')),
    PRIMARY KEY ("batch_id" AUTOINCREMENT) ON CONFLICT ABORT
) STRICT;
CREATE TABLE "STG_Batch_Step" (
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
CREATE TABLE "STG_Streaming_History_Audio" ( -- Source is Spotify json dump
	"id"	INTEGER NOT NULL UNIQUE,
	"ts"	TEXT,
	"platform"	TEXT,
	"ms_played"	INTEGER,
	"conn_country"	TEXT,
	"ip_addr"	TEXT,
	"master_metadata_track_name"	TEXT,
	"master_metadata_album_artist_name"	TEXT,
	"master_metadata_album_album_name"	TEXT,
	"spotify_track_uri"	TEXT,
	"episode_name"	TEXT,
	"episode_show_name"	TEXT,
	"spotify_episode_uri"	TEXT,
	"audiobook_title"	TEXT,
	"audiobook_uri"	TEXT,
	"audiobook_chapter_uri"	TEXT,
	"audiobook_chapter_title"	TEXT,
	"reason_start"	TEXT,
	"reason_end"	TEXT,
	"shuffle"	TEXT,
	"skipped"	TEXT,
	"offline"	TEXT,
	"offline_timestamp"	TEXT,
	"incognito_mode"	TEXT,
    "json_raw"          TEXT,
    "META_INGESTED_AT"   TEXT NOT NULL,   -- ISO-8601 or unix epoch
    "META_SOURCE"        TEXT NOT NULL,   -- file path OR API endpoint/call identifier
    "META_BATCH_ID"      TEXT,            -- Load-run identifier for grouping
	"ts_int"	INT,
	"ts_clean"	TEXT,
	PRIMARY KEY("id" AUTOINCREMENT) ON CONFLICT ABORT
) STRICT;
CREATE TABLE "STG_Tag_Enrichment" ( -- Source data is lastfm API
	"id"	INTEGER NOT NULL UNIQUE,
	"TK_DIM_Tags"	INTEGER,
	"name"	TEXT,
	"lastfm_json"	TEXT,
	"ts_added"	TEXT DEFAULT CURRENT_TIMESTAMP,
	"ts_updated"	TEXT,
	"retrieval_error"	INTEGER NOT NULL DEFAULT 0,
	"reach"	INTEGER,
	"total"	INTEGER,
	"summary"	TEXT,
    "META_INGESTED_AT"   TEXT NOT NULL,   -- ISO-8601 or unix epoch
    "META_SOURCE"        TEXT NOT NULL,   -- file path OR API endpoint/call identifier
    "META_BATCH_ID"      TEXT,            -- Load-run identifier for grouping
	PRIMARY KEY("id" AUTOINCREMENT) ON CONFLICT ABORT
) STRICT;
CREATE INDEX "ix_stg_streaming_history_audio_ts_track_uri" ON "STG_Streaming_History_Audio" (
	"ts"	ASC,
	"spotify_track_uri"
);
CREATE INDEX "ix_stg_streaming_history_audio_ts_episode_uri" ON "STG_Streaming_History_Audio" (
	"ts"	ASC,
	"spotify_episode_uri"
);
CREATE INDEX "ix_stg_streaming_history_audio_ts_chapter_uri" ON "STG_Streaming_History_Audio" (
	"ts"	ASC,
	"audiobook_chapter_uri"
);
CREATE UNIQUE INDEX "ux_dim_content_uri_current" ON 
    "DIM_Content"("spotify_content_uri") WHERE "is_current" = 1;
CREATE UNIQUE INDEX "ux_dim_creator_current" ON 
    "DIM_Creator"("name", "creator_type") WHERE "is_current" = 1;
CREATE INDEX idx_stg_batch_step_lookup ON "STG_Batch_Step" ("batch_id", "step_name");
CREATE TRIGGER trg_batch_log_no_open_predecessor
    BEFORE INSERT ON main.STG_Batch_Log
    WHEN EXISTS (
        SELECT 1 FROM main.STG_Batch_Log
                 WHERE status = 'running'
    )
    BEGIN
        SELECT RAISE(ABORT, 'Cannot open new batch. Previous batch not closed');
    END;
CREATE TRIGGER trg_batch_step_no_open_predecessor
    BEFORE INSERT ON main.STG_Batch_step
    WHEN EXISTS (
        SELECT 1 FROM main.STG_Batch_step
                 WHERE status IN ('running')
    )
    BEGIN
        SELECT RAISE(ABORT, 'Cannot open new step. Previous step not closed');
    END;
CREATE TRIGGER trg_step_requires_open_batch
BEFORE INSERT ON main.STG_Batch_step
WHEN (SELECT status FROM main.Stg_Batch_Log WHERE batch_id = NEW.batch_id) NOT IN ('running')
BEGIN
    SELECT RAISE(ABORT, 'Cannot record a step: batch is not running.');
END;
CREATE TRIGGER trg_close_requires_finished_steps
BEFORE UPDATE OF status ON main.STG_Batch_Log
WHEN NEW.status IN ('completed', 'failed')
     AND EXISTS (SELECT 1 FROM stg_batch_step
                 WHERE batch_id = NEW.batch_id AND status = 'running')
BEGIN
    SELECT RAISE(ABORT, 'Cannot close batch: a step is still running.');
END;
DELETE FROM "sqlite_sequence";
COMMIT;
