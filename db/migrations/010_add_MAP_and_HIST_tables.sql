CREATE TABLE main.MAP_Artist_Name_Alias (
    alias_name TEXT NOT NULL PRIMARY KEY,
    canonical_name TEXT NOT NULL
);

CREATE TABLE main.MAP_Content_Title_Alias (
    spotify_content_uri TEXT NOT NULL PRIMARY KEY,
    canonical_title TEXT NOT NULL
);

CREATE TABLE main.HIST_Creator_Name_Variant (
    canonical_name TEXT NOT NULL,
    alias_name TEXT NOT NULL,
    first_seen TEXT NOT NULL,
    last_seen TEXT NOT NULL,
    PRIMARY KEY (canonical_name, alias_name)
);
