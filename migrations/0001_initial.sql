-- ============================================================
-- Cruise Deck Plans - D1 Initial Schema
-- Migration: 0001_initial.sql
-- ============================================================

-- ─── Cruise Lines ────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS cruise_lines (
    id          TEXT PRIMARY KEY,           -- slug-based ID e.g. "royal-caribbean"
    name        TEXT NOT NULL,              -- "Royal Caribbean"
    slug        TEXT NOT NULL UNIQUE,       -- "royal-caribbean"
    logo_url    TEXT,                       -- R2 URL for logo
    website_url TEXT,
    created_at  TEXT NOT NULL DEFAULT (datetime('now')),
    updated_at  TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE INDEX IF NOT EXISTS idx_cruise_lines_slug ON cruise_lines(slug);

-- ─── Ships ───────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS ships (
    id                  TEXT PRIMARY KEY,   -- slug-based e.g. "wonder-of-the-seas"
    cruise_line_id      TEXT NOT NULL REFERENCES cruise_lines(id) ON DELETE CASCADE,
    name                TEXT NOT NULL,      -- "Wonder of the Seas"
    slug                TEXT NOT NULL,      -- "wonder-of-the-seas"
    imo_number          TEXT,               -- IMO 9838424
    year_built          INTEGER,
    gross_tonnage       INTEGER,            -- in GT
    passenger_capacity  INTEGER,
    number_of_decks     INTEGER,
    image_url           TEXT,               -- R2 hero image
    created_at          TEXT NOT NULL DEFAULT (datetime('now')),
    updated_at          TEXT NOT NULL DEFAULT (datetime('now')),

    UNIQUE(cruise_line_id, slug)
);

CREATE INDEX IF NOT EXISTS idx_ships_cruise_line ON ships(cruise_line_id);
CREATE INDEX IF NOT EXISTS idx_ships_slug ON ships(slug);
CREATE INDEX IF NOT EXISTS idx_ships_imo ON ships(imo_number);

-- ─── Decks ───────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS decks (
    id           TEXT PRIMARY KEY,
    ship_id      TEXT NOT NULL REFERENCES ships(id) ON DELETE CASCADE,
    deck_number  INTEGER NOT NULL,          -- 1 = lowest deck
    deck_name    TEXT NOT NULL,             -- "Deck 1", "Promenade Deck", etc.
    description  TEXT,
    has_plans    INTEGER NOT NULL DEFAULT 0 CHECK (has_plans IN (0, 1)),
    created_at   TEXT NOT NULL DEFAULT (datetime('now')),
    updated_at   TEXT NOT NULL DEFAULT (datetime('now')),

    UNIQUE(ship_id, deck_number)
);

CREATE INDEX IF NOT EXISTS idx_decks_ship ON decks(ship_id);

-- ─── Deck Plan Versions ───────────────────────────────────────
-- Each row = one snapshot of a deck plan image at a point in time.
-- When a ship is refurbished, a new version is added while the old one
-- is kept for historical comparison.
CREATE TABLE IF NOT EXISTS deck_plan_versions (
    id              TEXT PRIMARY KEY,
    deck_id         TEXT NOT NULL REFERENCES decks(id) ON DELETE CASCADE,

    -- Temporal validity
    valid_from      TEXT NOT NULL,          -- ISO date: "2022-03-01"
    valid_until     TEXT,                   -- NULL = still current

    -- R2 storage
    image_key       TEXT NOT NULL,          -- R2 object key
    thumbnail_key   TEXT,                   -- R2 thumbnail key
    source_url      TEXT,                   -- Original scrape source

    -- Image metadata
    image_hash      TEXT,                   -- SHA-256 for change detection
    image_format    TEXT CHECK (image_format IN ('png', 'jpg', 'svg', 'webp')),
    image_width     INTEGER,
    image_height    INTEGER,

    -- Version metadata
    label           TEXT,                   -- "Post-drydock 2023", "Launch"
    change_notes    TEXT,                   -- Free-text description of changes
    is_current      INTEGER NOT NULL DEFAULT 1 CHECK (is_current IN (0, 1)),

    created_at      TEXT NOT NULL DEFAULT (datetime('now')),
    updated_at      TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE INDEX IF NOT EXISTS idx_dpv_deck ON deck_plan_versions(deck_id);
CREATE INDEX IF NOT EXISTS idx_dpv_current ON deck_plan_versions(deck_id, is_current);
CREATE INDEX IF NOT EXISTS idx_dpv_valid_from ON deck_plan_versions(valid_from);
CREATE INDEX IF NOT EXISTS idx_dpv_hash ON deck_plan_versions(image_hash);

-- ─── Scrape Jobs ─────────────────────────────────────────────
-- Tracks scraping runs for auditing and scheduling.
CREATE TABLE IF NOT EXISTS scrape_jobs (
    id                  TEXT PRIMARY KEY,
    cruise_line_id      TEXT REFERENCES cruise_lines(id),
    ship_id             TEXT REFERENCES ships(id),
    status              TEXT NOT NULL DEFAULT 'pending'
                            CHECK (status IN ('pending', 'running', 'completed', 'failed', 'skipped')),
    scraper_engine      TEXT CHECK (scraper_engine IN ('crawl4ai', 'firecrawl')),
    started_at          TEXT,
    completed_at        TEXT,
    new_versions_found  INTEGER NOT NULL DEFAULT 0,
    error_message       TEXT,
    created_at          TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE INDEX IF NOT EXISTS idx_scrape_jobs_status ON scrape_jobs(status);
CREATE INDEX IF NOT EXISTS idx_scrape_jobs_ship ON scrape_jobs(ship_id);

-- ─── Cabins (future: populated by image analysis) ─────────────
CREATE TABLE IF NOT EXISTS cabins (
    id                    TEXT PRIMARY KEY,
    deck_id               TEXT NOT NULL REFERENCES decks(id) ON DELETE CASCADE,
    deck_plan_version_id  TEXT NOT NULL REFERENCES deck_plan_versions(id) ON DELETE CASCADE,

    cabin_number          TEXT NOT NULL,
    -- Normalized category across all cruise lines
    category              TEXT NOT NULL
                              CHECK (category IN ('inside', 'oceanview', 'balcony', 'mini-suite', 'suite', 'studio', 'other')),
    color_hex             TEXT,             -- As shown on plan

    -- Bounding box in plan image (0.0–1.0 normalized)
    bbox_x                REAL,
    bbox_y                REAL,
    bbox_w                REAL,
    bbox_h                REAL,

    created_at            TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE INDEX IF NOT EXISTS idx_cabins_deck ON cabins(deck_id);
CREATE INDEX IF NOT EXISTS idx_cabins_version ON cabins(deck_plan_version_id);

-- ─── Seed Data: Cruise Lines ──────────────────────────────────
INSERT OR IGNORE INTO cruise_lines (id, name, slug, website_url) VALUES
    ('royal-caribbean',  'Royal Caribbean',      'royal-caribbean',  'https://www.royalcaribbean.com'),
    ('carnival',         'Carnival Cruise Line',  'carnival',         'https://www.carnival.com'),
    ('ncl',              'Norwegian Cruise Line', 'ncl',              'https://www.ncl.com'),
    ('celebrity',        'Celebrity Cruises',     'celebrity',        'https://www.celebritycruises.com'),
    ('princess',         'Princess Cruises',      'princess',         'https://www.princess.com'),
    ('msc',              'MSC Cruises',           'msc',              'https://www.msccruises.com'),
    ('disney',           'Disney Cruise Line',    'disney',           'https://disneycruise.disney.go.com'),
    ('holland-america',  'Holland America Line',  'holland-america',  'https://www.hollandamerica.com');
