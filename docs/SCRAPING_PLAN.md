# Scraping Plan — Cruise Deck Plans

This document describes the strategy for collecting cruise ship deck plan data and images from public cruise line websites.

---

## 1. Target Sources

### Priority 1 — Large US Carriers (highest data quality, most ships)

| Cruise Line | Website | Ships | Deck Plan Format |
|-------------|---------|-------|-----------------|
| Royal Caribbean | royalcaribbean.com | ~28 | PNG images per deck |
| Carnival | carnival.com | ~24 | PNG/JPG images |
| Norwegian (NCL) | ncl.com | ~19 | PNG images |
| Celebrity Cruises | celebritycruises.com | ~15 | PNG images |
| Princess Cruises | princess.com | ~17 | PNG images |

### Priority 2 — European & Specialty Lines

| Cruise Line | Website | Ships | Notes |
|-------------|---------|-------|-------|
| MSC Cruises | msccruises.com | ~22 | May serve SVG or PDF |
| Disney Cruise Line | disneycruise.disney.go.com | ~6 | High-quality PNG |
| Holland America Line | hollandamerica.com | ~11 | PNG images |

### Priority 3 — Additional Sources
- Viking Ocean / River
- Oceania Cruises
- Regent Seven Seas
- Azamara

---

## 2. Legal Considerations

### 2.1 robots.txt Compliance

Before scraping any site, the scraper **must** check and honor `robots.txt`:

```python
# Example check via Crawl4AI
GET https://www.royalcaribbean.com/robots.txt
```

Key rules to enforce:
- Respect `Disallow` directives for deck plan paths
- Honor `Crawl-delay` if specified
- Do not scrape disallowed sections (booking flows, account pages, etc.)

### 2.2 Terms of Service

Each cruise line's ToS must be reviewed before scraping. Key considerations:

- **Deck plans are factual/functional works** — copyright protection is weaker than for creative works
- **Fair use applies** for archival, educational, and comparative purposes (particularly relevant in the US)
- **No scraping of personal data** — we only target deck plan images and ship metadata
- We do **not** redistribute images directly; the app serves them from our R2 bucket
- Include proper attribution (source URL stored in `deck_plan_versions.source_url`)

### 2.3 Image Usage Policy

- Store source URL alongside every image for attribution
- Do not scrape behind login walls
- If a cruise line sends a cease-and-desist, honor it immediately and purge their data
- Consider reaching out to cruise lines for official data partnerships as the project grows

---

## 3. Technical Approach

### 3.1 Crawl4AI (Primary Scraper)

**Endpoint:** `http://10.0.0.10:11235`

Crawl4AI is used for JavaScript-heavy pages where deck plan images are rendered dynamically.

```python
import httpx

CRAWL4AI_BASE = "http://10.0.0.10:11235"

async def scrape_ship_decks(ship_url: str) -> dict:
    """Scrape deck plan page using Crawl4AI."""
    payload = {
        "url": ship_url,
        "js_code": """
            // Wait for deck plan images to load
            await new Promise(r => setTimeout(r, 2000));
            // Expand all deck sections if collapsed
            document.querySelectorAll('[data-deck-toggle]').forEach(el => el.click());
            await new Promise(r => setTimeout(r, 1000));
        """,
        "wait_for": "img[src*='deck']",
        "screenshot": False,
        "extract_strategy": {
            "type": "css",
            "selector": "img[src*='deck'], img[alt*='deck'], img[alt*='Deck']",
            "fields": ["src", "alt", "data-deck-number"]
        }
    }
    async with httpx.AsyncClient(timeout=60) as client:
        resp = await client.post(f"{CRAWL4AI_BASE}/crawl", json=payload)
        return resp.json()
```

**Use cases:**
- React/Vue SPA cruise line sites
- Sites with lazy-loaded deck images
- Pages requiring JavaScript execution to reveal content

### 3.2 Firecrawl (Secondary Scraper)

**Endpoint:** `http://10.0.1.66:3002`

Firecrawl is used for full-site crawls to discover all deck plan URLs.

```python
FIRECRAWL_BASE = "http://10.0.1.66:3002"

async def discover_deck_plan_urls(cruise_line_base: str) -> list[str]:
    """Use Firecrawl to discover all deck plan URLs for a cruise line."""
    payload = {
        "url": cruise_line_base,
        "crawlOptions": {
            "includes": ["*deck*", "*ship*floor*", "*stateroom*"],
            "excludes": ["*booking*", "*login*", "*account*", "*cart*"],
            "limit": 500,
            "maxDepth": 4
        },
        "pageOptions": {
            "onlyMainContent": True
        }
    }
    async with httpx.AsyncClient(timeout=120) as client:
        resp = await client.post(f"{FIRECRAWL_BASE}/v0/crawl", json=payload)
        job = resp.json()
        # Poll for completion
        while True:
            status = await client.get(f"{FIRECRAWL_BASE}/v0/crawl/status/{job['jobId']}")
            data = status.json()
            if data["status"] == "completed":
                return [p["url"] for p in data["data"] if "deck" in p["url"].lower()]
            await asyncio.sleep(5)
```

**Use cases:**
- Initial discovery of all ship deck plan pages
- Sitemap-style crawls to find new ships added to a fleet

### 3.3 Per-Cruise-Line Strategies

#### Royal Caribbean
- Deck plans at: `royalcaribbean.com/cruise-ships/{ship-name}/deck-plans`
- Format: PNG images per deck, served from CDN
- Approach: Crawl4AI to render the page, extract all `<img>` tags matching deck numbers

#### Carnival
- Deck plans at: `carnival.com/cruise-ships/{ship-name}/deck-plans`
- Format: PNG images
- May require accepting cookies banner via Crawl4AI JS execution

#### NCL
- Deck plans at: `ncl.com/cruise-ship/{ship-name}/deck-plans`
- Format: PNG, sometimes SVG
- Interactive React SPA — use Crawl4AI with JS execution

#### Celebrity
- Parent company: Royal Caribbean Group — similar structure
- Deck plans at: `celebritycruises.com/ships/{ship-name}/deck-plans`

#### Princess
- Deck plans at: `princess.com/ships/{ship-slug}/deck-plans/`
- Format: PNG per deck

#### MSC
- European site — may have separate regional domains
- Use Firecrawl to discover correct URLs per ship

#### Disney
- `disneycruise.disney.go.com/ships/{ship-name}/`
- High-quality PNG deck plans
- Strict robots.txt — review carefully

#### Holland America
- `hollandamerica.com/en_US/ships/{ship-name}/deck-plans.html`
- Format: PNG

---

## 4. Data Extraction Strategy

### 4.1 Ship Discovery

1. Start from the cruise line's fleet/ships listing page
2. Use Firecrawl to crawl and extract all ship URLs
3. For each ship, navigate to the deck plans section
4. Extract: ship name, IMO number (if available), year built, total decks

### 4.2 Deck Plan Image Extraction

For each ship's deck plan page:

```python
# Pseudocode for image extraction
for deck_element in page.find_all_deck_sections():
    deck_number = extract_deck_number(deck_element)
    deck_name = extract_deck_name(deck_element)
    image_url = deck_element.find_image_url()
    
    # Download full-resolution image
    image_data = await download_image(image_url)
    image_hash = sha256(image_data)
    
    # Check if we already have this version
    existing = db.query(
        "SELECT id FROM deck_plan_versions WHERE image_hash = ?",
        [image_hash]
    )
    if not existing:
        # Store in R2 and record in D1
        r2_key = f"{cruise_line}/{ship_slug}/{deck_number}/{date}/{filename}"
        await r2.put(r2_key, image_data)
        await db.insert_version(deck_id, r2_key, image_hash, date)
```

### 4.3 Image Formats

Priority order for storage:
1. **SVG** — vector, perfect for zooming, smallest file size
2. **PNG** — lossless, good for diagrams
3. **WebP** — if offered; convert to PNG for archival
4. **JPG** — lossy; only store if no PNG available

Always store the original format + generate a WebP thumbnail for fast previews.

### 4.4 Metadata Extraction

Beyond images, extract:
- Ship name and internal ID used by the cruise line
- Deck number and name (e.g., "Deck 14 - Sun Deck")
- Cabin categories visible in the legend (inside/oceanview/balcony/suite)
- Color codes for each category from the legend

---

## 5. Image Storage Strategy (Cloudflare R2)

### 5.1 R2 Bucket Structure

```
cruise-deck-plan-images/
├── {cruise-line-slug}/
│   └── {ship-slug}/
│       ├── meta/
│       │   └── ship.jpg              # Ship hero image
│       └── decks/
│           └── {deck-number}/
│               ├── {YYYY-MM-DD}/
│               │   ├── plan.png      # Full resolution
│               │   └── thumb.webp   # 400px wide thumbnail
│               └── current -> {YYYY-MM-DD}/  # Symlink concept via metadata
```

### 5.2 R2 Object Metadata

Each R2 object stores custom metadata:
```json
{
  "cruise-line": "royal-caribbean",
  "ship": "wonder-of-the-seas",
  "deck": "14",
  "scraped-date": "2024-06-20",
  "source-url": "https://www.royalcaribbean.com/...",
  "image-hash": "sha256:abc123..."
}
```

### 5.3 Image Processing Pipeline

After downloading a deck plan image:

1. **Validate** — check it's actually an image (not a 404 HTML page)
2. **Deduplicate** — SHA-256 hash check against existing versions
3. **Resize** — generate 400px-wide WebP thumbnail
4. **Store** — upload original + thumbnail to R2
5. **Record** — insert `deck_plan_versions` row in D1
6. **Invalidate cache** — purge Cloudflare CDN cache for updated deck pages

---

## 6. Historical Tracking & Change Detection

### 6.1 Re-scrape Strategy

A ship's deck plans change when:
- The ship undergoes a dry dock refurbishment (typically every 5 years)
- The cruise line updates their website (rebranding, new deck plan tool)
- Minor cabin renumbering or category changes

**Change detection:**
```python
async def check_for_changes(ship_id: str) -> list[Change]:
    """Compare latest scraped image against stored version."""
    current_hash = db.get_current_hash(ship_id, deck_id)
    new_image = await scrape_deck_image(ship_id, deck_id)
    new_hash = sha256(new_image)
    
    if new_hash != current_hash:
        # Mark old version as superseded
        db.set_valid_until(old_version_id, today())
        # Store new version
        db.insert_new_version(deck_id, new_image, new_hash, today())
        return [Change(deck_id=deck_id, old_hash=current_hash, new_hash=new_hash)]
    return []
```

### 6.2 Version Labeling

When a new version is detected:
1. Auto-label as: `"Updated {YYYY-MM-DD}"`
2. If a major refurbishment is known (from industry news): allow manual labeling
3. Store `change_notes` with a diff summary when possible

---

## 7. Rate Limiting & Politeness

### 7.1 Per-Domain Throttling

```python
RATE_LIMITS = {
    "royalcaribbean.com": 2.0,    # seconds between requests
    "carnival.com":       2.0,
    "ncl.com":           3.0,
    "celebritycruises.com": 2.0,
    "princess.com":      2.0,
    "msccruises.com":    3.0,
    "disneycruise.disney.go.com": 5.0,  # stricter for Disney
    "hollandamerica.com": 2.0,
    "default":           3.0,
}
```

### 7.2 Scraping Hours

Run scraping jobs during **off-peak hours** for the target site:
- US cruise lines: 2 AM – 6 AM ET
- European cruise lines: 2 AM – 6 AM CET

### 7.3 User-Agent

Use a descriptive, honest User-Agent:
```
DeckPlans-Archiver/1.0 (+https://github.com/dylanl321/cruise-deck-plans; archival purposes)
```

### 7.4 Retry Policy

```python
RETRY_CONFIG = {
    "max_attempts": 3,
    "backoff_factor": 2,       # exponential backoff
    "status_codes_to_retry": [429, 500, 502, 503, 504],
    "retry_delay_base": 10,    # seconds
}
```

### 7.5 Circuit Breaker

If a domain returns >5 consecutive errors, pause scraping that domain for 24 hours and alert via notification.

---

## 8. Data Normalization

Each cruise line uses different conventions. The normalization layer maps these to our schema:

### 8.1 Cabin Category Normalization

| Cruise Line Label | Our Category |
|-------------------|-------------|
| Interior, Inside | `inside` |
| Ocean View, Oceanview | `oceanview` |
| Balcony, Veranda | `balcony` |
| Mini Suite, Junior Suite | `mini-suite` |
| Suite, Grand Suite, Royal Suite | `suite` |
| Studio (NCL solo cabins) | `studio` |

### 8.2 Deck Number Normalization

- Some lines use named decks only ("Promenade", "Lido") — extract the number from context
- Store both the cruise line's original name AND a numeric index
- Disney uses deck names without numbers — assign sequential numbers from bottom to top

### 8.3 Ship Name Normalization

- Strip "MS " / "MV " / "SS " prefixes for `slug` generation
- Slug: lowercase, hyphens, ASCII only
- Example: `"Wonder of the Seas"` → `"wonder-of-the-seas"`

---

## 9. Cron Job Schedule

Scraping jobs run as **Cloudflare Workers Cron Triggers** or external cron calling a Worker endpoint.

### 9.1 Schedule

```
# wrangler.jsonc triggers (add to config when ready)
"triggers": {
    "crons": [
        "0 6 * * *",    # Daily: check for homepage changes (fast, HTTP HEAD requests)
        "0 2 * * 1",    # Weekly Monday: full re-scrape of all ships
        "0 0 1 * *"     # Monthly: deep crawl for new ships added to fleets
    ]
}
```

### 9.2 Job Priorities

| Frequency | Job |
|-----------|-----|
| Daily | Check last-modified headers for known deck plan URLs |
| Weekly | Full re-scrape of 1/4 of ships (rotate through all ships monthly) |
| Monthly | Full fleet discovery crawl (find new ships) |
| On-demand | Manual trigger for specific ship after dry dock announcement |

### 9.3 Job Queue

For large scraping runs, use a queue-based approach:
1. Cron creates a scrape job record in D1 (`scrape_jobs` table)
2. Worker picks up pending jobs
3. Worker updates job status as it runs
4. On completion, records new `deck_plan_versions` and updates `scrape_jobs`

---

## 10. Scraping Implementation Roadmap

- [ ] Phase 1: Manual seed — hand-collect plans for 10 flagship ships
- [ ] Phase 2: Crawl4AI scraper for Royal Caribbean (largest fleet)
- [ ] Phase 3: Extend to Carnival, NCL, Celebrity
- [ ] Phase 4: Remaining priority 1 & 2 lines
- [ ] Phase 5: Automated cron + change detection pipeline
- [ ] Phase 6: Image analysis for cabin-level data extraction
