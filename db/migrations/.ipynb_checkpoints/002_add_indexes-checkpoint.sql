-- Indices --------------------------------------
CREATE INDEX IF NOT EXISTS "ix_stg_streaming_history_audio_ts_track_uri" ON "STG_Streaming_History_Audio" (
	"ts"	ASC,
	"spotify_track_uri"
);
CREATE INDEX IF NOT EXISTS "ix_stg_streaming_history_audio_ts_episode_uri" ON "STG_Streaming_History_Audio" (
	"ts"	ASC,
	"spotify_episode_uri"
);
CREATE INDEX IF NOT EXISTS "ix_stg_streaming_history_audio_ts_chapter_uri" ON "STG_Streaming_History_Audio" (
	"ts"	ASC,
	"audiobook_chapter_uri"
);
CREATE UNIQUE INDEX "ux_dim_content_uri_current" ON 
    "DIM_Content"("spotify_content_uri") WHERE "is_current" = 1;
CREATE UNIQUE INDEX "ux_dim_creator_current" ON 
    "DIM_Creator"("name", "creator_type") WHERE "is_current" = 1;