# Data Model — Cruise Deck Plans

This document describes the full data model for the Cruise Deck Plans application, including the D1 (SQLite) schema, relationships, design decisions, and query patterns.

---

## Overview

The data model is designed around three core concepts:

1. **Ships** — physical vessels owned by cruise lines, organized hierarchically
2. **Deck Plans** — images of ship deck layouts, versioned over time
3. **Change Tracking** — the delta between plan versions (cabins added, removed, renumbered)

---

## Entity-Relationship Diagram

```
cruise_lines
    │  1
    │  ↓ N
  ships
    │  1
    │  ↓ N
  decks
    │  1
    │  ↓ N
  deck_plan_versions
    │  1
    │  ↓ N
  cabins (future)
```

---

## Tables

### `cruise_lines`

Top-level brand entity. Maps to the company that operates the fleet.

| Column | Type | Constraints | Description |
|--------|------|-------------|-------------|
| `id` | TEXT | PK | Slug-based, e.g. `royal-caribbean` |
| `name` | TEXT | NOT NULL | Display name: `"Royal Caribbean"` |
| `slug` | TEXT | NOT NULL, UNIQUE | URL-safe: `"royal-caribbean"` |
| `logo_url` | TEXT | NULL | R2 URL for cruise line logo |
| `website_url` | TEXT | NULL | Official website |
| `created_at` | TEXT | NOT NULL | ISO datetime |
| `updated_at` | TEXT | NOT NULL | ISO datetime |

**Indexes:** `slug`

**Seeded rows (8):** Royal Caribbean, Carnival, NCL, Celebrity, Princess, MSC, Disney, Holland America

---

### `ships`

Individual ships within a fleet. Each ship has one or more decks.

| Column | Type | Constraints | Description |
|--------|------|-------------|-------------|
| `id` | TEXT | PK | Slug-based: `wonder-of-the-seas` |
| `cruise_line_id` | TEXT | FK → cruise_lines | Parent cruise line |
| `name` | TEXT | NOT NULL | `"Wonder of the Seas"` |
| `slug` | TEXT | NOT NULL | URL slug within cruise line |
| `imo_number` | TEXT | NULL | IMO ship ID (unique globally) |
| `year_built` | INTEGER | NULL | Year of original construction |
| `gross_tonnage` | INTEGER | NULL | GT (e.g. 236857) |
| `passenger_capacity` | INTEGER | NULL | Max double occupancy |
| `number_of_decks` | INTEGER | NULL | Total number of decks |
| `image_url` | TEXT | NULL | R2 hero/profile image |
| `created_at` | TEXT | NOT NULL | ISO datetime |
| `updated_at` | TEXT | NOT NULL | ISO datetime |

**Indexes:** `cruise_line_id`, `slug`, `imo_number`  
**Unique constraint:** `(cruise_line_id, slug)` — slugs are unique within a cruise line

**Notes:**
- `imo_number` is the best globally unique identifier for ships; use when available
- `year_built` refers to original construction; refurbishments are tracked via `deck_plan_versions`

---

### `decks`

One row per physical deck on a ship. Decks are numbered from 1 (lowest) upward.

| Column | Type | Constraints | Description |
|--------|------|-------------|-------------|
| `id` | TEXT | PK | Generated UUID |
| `ship_id` | TEXT | FK → ships | Parent ship |
| `deck_number` | INTEGER | NOT NULL | Physical position (1 = bottom) |
| `deck_name` | TEXT | NOT NULL | `"Deck 14"` or `"Promenade Deck"` |
| `description` | TEXT | NULL | Optional: `"Pool and entertainment area"` |
| `has_plans` | INTEGER | NOT NULL | Boolean (0/1): has any plan images |
| `created_at` | TEXT | NOT NULL | ISO datetime |
| `updated_at` | TEXT | NOT NULL | ISO datetime |

**Indexes:** `ship_id`  
**Unique constraint:** `(ship_id, deck_number)` — one row per deck per ship

**Notes:**
- `deck_number` is the canonical sort key; `deck_name` is display only
- `has_plans` is a denormalized flag for fast UI queries (avoid join to `deck_plan_versions`)

---

### `deck_plan_versions`

The core of the versioning system. Each row is a specific version of a deck plan image, valid for a date range.

| Column | Type | Constraints | Description |
|--------|------|-------------|-------------|
| `id` | TEXT | PK | UUID |
| `deck_id` | TEXT | FK → decks | Parent deck |
| `valid_from` | TEXT | NOT NULL | ISO date the plan became valid |
| `valid_until` | TEXT | NULL | ISO date superseded; NULL = still current |
| `image_key` | TEXT | NOT NULL | R2 object key for full-res image |
| `thumbnail_key` | TEXT | NULL | R2 object key for thumbnail |
| `source_url` | TEXT | NULL | Original URL the image was scraped from |
| `image_hash` | TEXT | NULL | SHA-256 of image bytes (change detection) |
| `image_format` | TEXT | NULL | `png`, `jpg`, `svg`, `webp` |
| `image_width` | INTEGER | NULL | Pixels (null for SVG) |
| `image_height` | INTEGER | NULL | Pixels (null for SVG) |
| `label` | TEXT | NULL | Human label: `"Post-drydock 2023"` |
| `change_notes` | TEXT | NULL | Description of what changed |
| `is_current` | INTEGER | NOT NULL | Boolean: 1 = latest version |
| `created_at` | TEXT | NOT NULL | ISO datetime |
| `updated_at` | TEXT | NOT NULL | ISO datetime |

**Indexes:** `deck_id`, `(deck_id, is_current)`, `valid_from`, `image_hash`

**Key design decisions:**

1. **Temporal validity pattern** — `valid_from` / `valid_until` form a non-overlapping timeline for each deck's plans. When a new version is scraped, the old row's `valid_until` is set to today, and `is_current` is set to 0.

2. **`is_current` denormalization** — technically derivable from `valid_until IS NULL`, but the explicit boolean makes common queries much faster:
   ```sql
   SELECT * FROM deck_plan_versions WHERE deck_id = ? AND is_current = 1
   ```

3. **`image_hash` for deduplication** — before storing a new version, we check if the hash already exists. This prevents re-recording unchanged plans after periodic re-scrapes.

4. **`source_url` for attribution** — always stored for legal/attribution purposes.

---

### `scrape_jobs`

Audit log of all scraping runs. Used for monitoring, debugging, and scheduling.

| Column | Type | Constraints | Description |
|--------|------|-------------|-------------|
| `id` | TEXT | PK | UUID |
| `cruise_line_id` | TEXT | FK → cruise_lines, NULL | Target cruise line (null = all) |
| `ship_id` | TEXT | FK → ships, NULL | Specific ship target (null = whole line) |
| `status` | TEXT | NOT NULL | `pending`, `running`, `completed`, `failed`, `skipped` |
| `scraper_engine` | TEXT | NULL | `crawl4ai` or `firecrawl` |
| `started_at` | TEXT | NULL | When the job began running |
| `completed_at` | TEXT | NULL | When the job finished |
| `new_versions_found` | INTEGER | NOT NULL | Count of new plan versions discovered |
| `error_message` | TEXT | NULL | Error details if `status = failed` |
| `created_at` | TEXT | NOT NULL | ISO datetime |

---

### `cabins` (Future)

Individual cabin records extracted from deck plan images via OCR/image analysis. Populated by the image analysis pipeline (not yet implemented).

| Column | Type | Constraints | Description |
|--------|------|-------------|-------------|
| `id` | TEXT | PK | UUID |
| `deck_id` | TEXT | FK → decks | Parent deck |
| `deck_plan_version_id` | TEXT | FK → deck_plan_versions | Which version this cabin is from |
| `cabin_number` | TEXT | NOT NULL | As printed: `"14123"` |
| `category` | TEXT | NOT NULL | Normalized: `inside`, `oceanview`, `balcony`, `mini-suite`, `suite`, `studio`, `other` |
| `color_hex` | TEXT | NULL | Color on source plan: `"#4A90D9"` |
| `bbox_x` | REAL | NULL | Bounding box X (0–1 normalized) |
| `bbox_y` | REAL | NULL | Bounding box Y (0–1 normalized) |
| `bbox_w` | REAL | NULL | Bounding box width (0–1 normalized) |
| `bbox_h` | REAL | NULL | Bounding box height (0–1 normalized) |
| `created_at` | TEXT | NOT NULL | ISO datetime |

---

## Common Query Patterns

### Get all decks for a ship with their latest plan

```sql
SELECT
    d.id,
    d.deck_number,
    d.deck_name,
    dpv.image_key,
    dpv.thumbnail_key,
    dpv.valid_from,
    dpv.label
FROM decks d
LEFT JOIN deck_plan_versions dpv
    ON dpv.deck_id = d.id AND dpv.is_current = 1
WHERE d.ship_id = 'wonder-of-the-seas'
ORDER BY d.deck_number DESC;
```

### Get all versions of a specific deck (for version picker)

```sql
SELECT
    id,
    valid_from,
    valid_until,
    label,
    change_notes,
    is_current
FROM deck_plan_versions
WHERE deck_id = ?
ORDER BY valid_from DESC;
```

### Detect ships with recent changes (for "Changes" feed)

```sql
SELECT
    s.name AS ship_name,
    s.id AS ship_id,
    d.deck_number,
    d.deck_name,
    dpv.valid_from,
    dpv.label,
    dpv.change_notes
FROM deck_plan_versions dpv
JOIN decks d ON d.id = dpv.deck_id
JOIN ships s ON s.id = d.ship_id
WHERE dpv.valid_from >= date('now', '-90 days')
  AND dpv.is_current = 1
ORDER BY dpv.valid_from DESC
LIMIT 50;
```

### Find all versions for a comparison query

```sql
SELECT
    dpv.id,
    dpv.valid_from,
    dpv.image_key,
    dpv.label,
    d.deck_number,
    s.name AS ship_name
FROM deck_plan_versions dpv
JOIN decks d ON d.id = dpv.deck_id
JOIN ships s ON s.id = d.ship_id
WHERE s.id = ?
  AND d.deck_number = ?
ORDER BY dpv.valid_from DESC;
```

---

## Data Integrity Rules

1. **Only one current version per deck** — when adding a new version, always set the previous `is_current = 0` and `valid_until = today()` in the same transaction
2. **No overlapping date ranges** — `valid_from` of the new version must be ≥ `valid_until` of the previous version
3. **Image key must exist in R2** — enforced at the application layer before insert
4. **Hash deduplication** — check `image_hash` before inserting to avoid duplicate versions

---

## TypeScript Interfaces

See [`src/lib/types.ts`](../src/lib/types.ts) for the full TypeScript representation of all entities, including extended types like `ShipWithCruiseLine` and `DeckWithLatestPlan`.

---

## Future Considerations

- **Full-text search** on ship names via D1 FTS5 extension
- **Vectorize** embeddings of deck plan images for similarity search (find ships with similar layouts)
- **Cabin change tracking table** — diff between two `deck_plan_version` cabin sets
- **User annotations** — allow users to annotate specific cabins or areas on deck plans
