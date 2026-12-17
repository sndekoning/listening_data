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

### 1.5 Content Granularity: Chapters and Episodes versus Books and Shows

Fact rows are plays of chapters (audiobooks) and episodes (podcasts), not of books or shows. The design therefore distinguishes two levels: the chapter or episode is the content row referenced by facts, and the book or show carries its own dimension. A subtype that mixes both levels (for example, chapter-level fact rows pointing at book-level fields) is inconsistent and rejected.

### 1.6 Boolean-Like Fact Columns

The fact table columns `shuffle`, `skipped`, `offline`, and `incognito_mode` are stored as `INTEGER` 0/1 rather than `TEXT`. Source exports vary between `'true'`, `'True'`, and `'1'` string formats; integer flags avoid comparison ambiguity.

### 1.7 Playlist Membership Context

Spotify's data does not include the playlist context of individual play events, and only includes membership of user-created playlists. The schema is nevertheless designed so that playlist context can be attached to play events in the future, once a reliable source is found.

## 2. ETL Design

### 2.1 Staging Table Naming

Staging tables are named after the source filenames they load. Each source file from the Spotify export maps to a staging table whose name follows the source filename, making the lineage between raw files and staged data explicit and predictable.

## 3. Conventions

### 3.1 Layered Project Structure

The project follows a layered design for the MSSQL-to-SQLite migration:

- `../db/connection.py` for database connectivity.
- `../db/migrate.py` for schema migrations.
- `../db/procs` for stored procedures and equivalent logic.
- `../scripts` for operational scripts.

### 3.2 Python Type Hints

All Python functions carry complete type hints, in both project code and any code examples. Mixed annotated and unannotated signatures are not acceptable.

### 3.3 SQLite Timestamp Convention

`CURRENT_TIMESTAMP` is the default convention for now-timestamps in SQLite. `datetime('now', ...)` is used only when modifiers such as `'localtime'` or `'subsec'` are genuinely required.