# Design Decisions - Personal Listening Analysis

This document records the design decisions agreed upon for the Personal Listening Analysis project. It serves as the reference for schema design, ETL behaviour, and coding conventions.

## 1. Schema Design: Supertype/Subtype Model

The warehouse uses a supertype/subtype model for content: `DIM_Content` is the supertype, with `DIM_Song`, `DIM_Podcast`, and `DIM_Audiobook` as subtypes.

### 1.1 Bridge Tables Implement True Many-to-Many Relationships

Bridge tables must not carry single-column `UNIQUE` constraints on their foreign key columns. Per-column uniqueness collapses the relationship to one-to-one or many-to-one and prevents multiple facts or dimensions from referencing the same entity. Uniqueness, where required, is expressed as composite constraints spanning the full relationship.

### 1.2 Natural Keys as Deduplication Anchors

Every content dimension requires a unique natural key so that ETL re-runs can reliably answer whether a row already exists, rather than inserting duplicates under new auto-increment ids:

- Track URI for `DIM_Song`.
- Show URI for the podcast dimension.
- Playlist URI for `DIM_Playlist`.
- Tag name for `DIM_Tag`.

The source URI is ideally hoisted to `DIM_Content` with a unique constraint, so deduplication happens once at the supertype level.

### 1.3 Creator Typing and Integrity

- `DIM_Creator` carries a `creator_type` column, enabling symmetric filtering and grouping across creator kinds.
- `DIM_Creator.name` is `NOT NULL`.
- `DIM_Content.content_type` is protected by a check constraint:

```sql
CHECK (content_type IN ('song', 'podcast', 'audiobook'))
```

This prevents typo'd type values from silently corrupting subtype joins.

- Optional hardening: `UNIQUE("id", "content_type")` on `DIM_Content`, with each subtype defining a composite foreign key `(id, content_type)` referencing it, so SQLite enforces the type/subtype match.

### 1.4 Subtype Integrity Rules

- Subtype identifiers are both primary key and foreign key to the supertype.
- Name columns in subtypes are `NOT NULL`.

### 1.5 Content Granularity: Episode and Chapter Grain with Flattened Parent Levels

Fact rows are plays of chapters (audiobooks) and episodes (podcasts), not of books or shows. The hierarchy on the podcast side is podcaster, then show, then episode; the song side is artist, then album, then track. These map symmetrically:

- `DIM_Podcaster` mirrors `DIM_Artist` at creator grain.
- `DIM_Podcast` mirrors `DIM_Song` at episode and track grain respectively.
- Show attributes are flattened onto `DIM_Podcast` episode rows, exactly as album attributes are flattened onto `DIM_Song` track rows.

Repeated listens of an episode, or multiple sessions of a single episode, resolve through `streaming_events` at the same grain as repeated plays of a track. A subtype that mixes both levels (for example, chapter-level fact rows pointing at book-level fields) is inconsistent and rejected.

The audiobook hierarchy follows the same flattening principle. `DIM_Audiobook` is defined at chapter grain, the counterpart of the episode and track grain of `DIM_Podcast` and `DIM_Song`, and book-level attributes are carried on chapter rows, exactly as show attributes are carried on episode rows and album attributes on track rows.

Within `DIM_Creator`, the audiobook author is the counterpart of the podcast podcaster and the song artist. The full creator hierarchy is therefore symmetric across all content types: author to book to chapter corresponds to podcaster to show to episode, and artist to album to track.

Known costs of the flattening, accepted deliberately for symmetry: show-level and book-level fields are duplicated per episode or chapter row, parent metadata updates fan out across those rows, and show- or book-level analysis requires grouping. These costs are identical to those already accepted for album attributes on `DIM_Song`.

### 1.6 Boolean-Like Fact Columns

The fact table columns `shuffle`, `skipped`, `offline`, and `incognito_mode` are stored as `INTEGER` 0/1 rather than `TEXT`. Source exports vary between `'true'`, `'True'`, and `'1'` string formats; integer flags avoid comparison ambiguity.

### 1.7 Playlist Membership Context

Spotify's data does not include the playlist context of individual play events, and only includes membership of user-created playlists. The schema is nevertheless designed so that playlist context can be attached to play events in the future, once a reliable source is found.

## 2. ETL Design

### 2.1 Staging Table Naming

Staging tables are named after the source filenames they load. Each source file from the Spotify export maps to a staging table whose name follows the source filename, making the lineage between raw files and staged data explicit and predictable.

### 2.2 Historical Name Changes: Current Truth Plus Alias Mapping

Approximately 72 records in the source data changed title or artist spelling at some point in history. Streaming history rows carry metadata as it stood at each play, so the same track URI can appear under multiple spellings. Two design principles apply:

1. Identity never fragments. Dimensions hold current truth only (one row per entity, latest spelling). Because the same content URI always denotes the same entity, the URI is the stable identity anchor; name-based matching alone would silently split one artist across multiple `DIM_Creator` rows.
2. Historical truth is preserved in side tables, not in the dimensions. Curated alias maps (`MAP_Artist_Name_Alias`, `MAP_Content_Title_Alias`) resolve every historical spelling to its canonical entity during load. Name-history tables (`HIST_Creator_Name_Variant`, `HIST_Content_Title_Variant`) record each observed spelling with its first and last seen event timestamp, making historical spellings queryable without time-aware joins anywhere else in the warehouse.

Full Type 2 slowly changing dimensions were considered and rejected: they would require every fact load and analytical query to be time-aware, a permanent complexity cost that period-accurate name reporting does not justify in a personal listening analysis.

Note that first-seen and last-seen values in the history tables are approximations bounded by listening activity: a rename is observed only at the first play occurring after the change.

### 2.3 Unknown Creator Sentinel

`DIM_Content.creator_id` uses `0` as a sentinel value for content rows whose creator information is unknown at load time (notably podcast and audiobook content pending their creator loads). The value is intentional and documented in the load scripts; it is not a data integrity defect.

## 3. Conventions

### 3.1 Layered Project Structure

The project follows a layered design for the MSSQL-to-SQLite migration:

- `db/connection.py` for database connectivity.
- `db/migrate.py` for schema migrations.
- `db/procs/` for stored procedures and equivalent logic.
- `scripts/` for operational scripts.

### 3.2 Python Type Hints

All Python functions carry complete type hints, in both project code and any code examples. Mixed annotated and unannotated signatures are not acceptable.

### 3.3 SQLite Timestamp Convention

`CURRENT_TIMESTAMP` is the default convention for now-timestamps in SQLite. `datetime('now', ...)` is used only when modifiers such as `'localtime'` or `'subsec'` are genuinely required.