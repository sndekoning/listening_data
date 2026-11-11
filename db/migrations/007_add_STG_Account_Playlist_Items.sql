ALTER TABLE "STG_Account_Playlist1" DROP COLUMN	"addedDate";
ALTER TABLE "STG_Account_Playlist1" DROP COLUMN	"track_trackName";
ALTER TABLE "STG_Account_Playlist1" DROP COLUMN	"track_artistName";
ALTER TABLE "STG_Account_Playlist1" DROP COLUMN	"track_albumName";
ALTER TABLE "STG_Account_Playlist1" DROP COLUMN	"track_trackUri";
ALTER TABLE "STG_Account_Playlist1" DROP COLUMN	"localTrack_uri";

CREATE TABLE  IF NOT EXISTS "STG_Account_Playlist_Tracks" ( -- Source is Spotify json dump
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
    "META_BATCH_ID"      TEXT,
    "json_raw" TEXT NOT NULL,            -- Load-run identifier for grouping
	PRIMARY KEY("id" AUTOINCREMENT) ON CONFLICT ABORT
) STRICT;