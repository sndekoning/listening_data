-- BRIDGE TABLES --------------------------------
CREATE TABLE IF NOT EXISTS "BRIDGE_Content_Playlist" ( -- Repoint to version DIM_Content on ETL
	"content_id"	INTEGER NOT NULL,
    "playlist_id"	INTEGER NOT NULL,
	PRIMARY KEY("content_id", "playlist_id") ON CONFLICT ABORT,
    CONSTRAINT "fk_bridge_content_playlist_dim_content" FOREIGN KEY("content_id") REFERENCES "DIM_Content"("id"),
    CONSTRAINT "fk_bridge_content_playlist_dim_playlist" FOREIGN KEY("playlist_id") REFERENCES "DIM_Playlist"("id")
) STRICT;
CREATE TABLE IF NOT EXISTS "BRIDGE_Song_Tag" ( -- Repoint to version DIM_Song on ETL
	"song_id"	INTEGER NOT NULL,
    "tag_id"	INTEGER NOT NULL,
	PRIMARY KEY("song_id", "tag_id") ON CONFLICT ABORT,
    CONSTRAINT "fk_bridge_song_tag_dim_song" FOREIGN KEY("song_id") REFERENCES "DIM_Song"("id"),
    CONSTRAINT "fk_bridge_song_tag_dim_tag" FOREIGN KEY("tag_id") REFERENCES "DIM_Tag"("id")
) STRICT;

-- DIMENSION TABLES -----------------------------
CREATE TABLE IF NOT EXISTS "DIM_Artist" ( -- SCD Type 2, select attributes will be updated on the record.
	"id"	INTEGER NOT NULL UNIQUE,
	-- "tk_staging"	INT NOT NULL UNIQUE, -- No seperate staging table for creator/artist info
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
CREATE TABLE IF NOT EXISTS "DIM_Audiobook" ( -- SCD Type 2, Grain is chapter, book attributes will be flattened on this table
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
CREATE TABLE IF NOT EXISTS "DIM_Author" ( -- SCD Type 2, select attributes will be updated on the record.
	"id"	INTEGER NOT NULL UNIQUE,
    -- "tk_staging"	INT NOT NULL UNIQUE, -- No seperate staging table for creator/artist info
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
CREATE TABLE IF NOT EXISTS "DIM_Content" ( -- SCD Type 2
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
CREATE TABLE IF NOT EXISTS "DIM_Creator" ( -- SCD Type 2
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
CREATE TABLE IF NOT EXISTS "DIM_Country" ( -- Static dimension
    "code"	TEXT NOT NULL UNIQUE,
	"name"	TEXT NOT NULL,
	"full_name"	TEXT NOT NULL,
	"iso3"	TEXT NOT NULL,
	"number"	TEXT NOT NULL,
	"continent_code"	TEXT NOT NULL,
    "continent_name" TEXT NOT NULL,
    PRIMARY KEY("code") ON CONFLICT ABORT
) STRICT;
CREATE TABLE IF NOT EXISTS "DIM_Date" (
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
CREATE TABLE IF NOT EXISTS "DIM_Playlist" ( -- SCD Type 1. No history of number of followers will be tracked.  I'm not an influencer.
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
CREATE TABLE IF NOT EXISTS "DIM_Podcast" ( -- SCD Type 2, Grain is episode, show attributes will be flattened on this table.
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
CREATE TABLE IF NOT EXISTS "DIM_Podcaster" ( -- SCD Type 2, select attributes will be updated on the record.
	"id"	INTEGER NOT NULL UNIQUE,
    -- "tk_staging"	INT NOT NULL UNIQUE, -- No seperate staging table for creator/artist info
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
CREATE TABLE IF NOT EXISTS "DIM_Song" ( -- SCD Type 2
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
CREATE TABLE IF NOT EXISTS "DIM_Tag" ( -- SCD Type 1
	"id"	INTEGER NOT NULL UNIQUE,
    "name"	TEXT NOT NULL UNIQUE, --  Normalize on load (lowercase, trim) + UNIQUE.
	"type"	TEXT NOT NULL DEFAULT 'TAG',
    "created_at" TEXT NOT NULL,
    "updated_at" TEXT NOT NULL,    
	PRIMARY KEY("id" AUTOINCREMENT) ON CONFLICT ABORT,
    CHECK ("type" IN ('TAG', 'JUNK', 'COUNTRY', 'GENRE', 'SUBGENRE')) -- Perhaps other types to be added e.g. 'MOOD'
) STRICT;

-- FACT TABLES ----------------------------------
CREATE TABLE IF NOT EXISTS "FCT_Streaming_Event" (
	"id"	INTEGER NOT NULL UNIQUE,
	"tk_staging"	INT NOT NULL UNIQUE,
    "ts" TEXT NOT NULL,
    "date_played_id" INT NOT NULL,
    "content_id" INT NOT NULL,
    "playlist_id" INT NOT NULL DEFAULT 0, -- 0 is Unknown playlist
	"platform"	TEXT NOT NULL,
	"ms_played"	INTEGER NOT NULL,
	"conn_country_code"	TEXT,
	--"ip_addr"	TEXT NOT NULL, -- Dropped from model, but kept in source files. It should only be my own ip, and otherwise useful for hack analyses.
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

-- STAGING TABLES -------------------------------
/*
META_SOURCE: format "prefix":"path or partial header"
META_BATCH_ID: UUID
*/
CREATE TABLE IF NOT EXISTS "STG_Account_Inferences" ( -- Source is Spotify json dump, data not yet integrated in datamodel
	"id"	INTEGER NOT NULL UNIQUE,
	"inferences"	TEXT,
    "META_INGESTED_AT"   TEXT NOT NULL,   -- ISO-8601 or unix epoch
    "META_SOURCE"        TEXT NOT NULL,   -- file path OR API endpoint/call identifier
    "META_BATCH_ID"      TEXT,            -- Load-run identifier for grouping
	PRIMARY KEY("id" AUTOINCREMENT) ON CONFLICT ABORT
) STRICT;
CREATE TABLE IF NOT EXISTS "STG_Account_Marquee" ( -- Source is Spotify json dump, data not yet integrated in datamodel
	"id"	INTEGER NOT NULL UNIQUE,
	"artistName"	TEXT,
	"segment"	TEXT,
    "META_INGESTED_AT"   TEXT NOT NULL,   -- ISO-8601 or unix epoch
    "META_SOURCE"        TEXT NOT NULL,   -- file path OR API endpoint/call identifier
    "META_BATCH_ID"      TEXT,            -- Load-run identifier for grouping
	PRIMARY KEY("id" AUTOINCREMENT) ON CONFLICT ABORT
) STRICT;
CREATE TABLE IF NOT EXISTS "STG_Account_Playlist1" ( -- Source is Spotify json dump
	"id"	INTEGER NOT NULL UNIQUE,
	"addedDate"	TEXT,
	"track_trackName"	TEXT,
	"track_artistName"	TEXT,
	"track_albumName"	TEXT,
	"track_trackUri"	TEXT,
	"localTrack_uri"	TEXT,
	"name"	TEXT,
	"lastModifiedDate"	TEXT,
	"collaborators"	TEXT,
	"numberOfFollowers"	INTEGER,
	"description"	TEXT,
    "META_INGESTED_AT"   TEXT NOT NULL,   -- ISO-8601 or unix epoch
    "META_SOURCE"        TEXT NOT NULL,   -- file path OR API endpoint/call identifier
    "META_BATCH_ID"      TEXT,            -- Load-run identifier for grouping
	PRIMARY KEY("id" AUTOINCREMENT) ON CONFLICT ABORT
) STRICT;
CREATE TABLE IF NOT EXISTS "STG_Artist_Info_Raw" ( -- Source is lastfm API with artist extracted from stg_streaming_history_audio.master_metadata_album_artist_name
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
CREATE TABLE IF NOT EXISTS "STG_Streaming_History_Audio" ( -- Source is Spotify json dump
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
CREATE TABLE IF NOT EXISTS "STG_Tag_Enrichment" ( -- Source data is lastfm API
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
