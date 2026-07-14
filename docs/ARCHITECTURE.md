# Architecture — Cruise Deck Plans

This document describes the overall system architecture for the Cruise Deck Plans application.

---

## System Overview

```
┌─────────────────────────────────────────────────────────────┐
│                        Users (Browser)                       │
└──────────────────────────┬──────────────────────────────────┘
                           │ HTTPS
                           ▼
┌─────────────────────────────────────────────────────────────┐
│                   Cloudflare CDN / Pages                     │
│                                                             │
│  ┌──────────────────────────────────────────────────────┐   │
│  │              SvelteKit App (SSR + SPA)               │   │
│  │                                                      │   │
│  │  Routes:                                             │   │
│  │    /                    → Homepage                   │   │
│  │    /ships               → Cruise line listing        │   │
│  │    /ships/[shipId]      → Ship detail + deck picker  │   │
│  │    /ships/[shipId]/[deckId] → Deck plan viewer       │   │
│  │    /compare             → Side-by-side comparison    │   │
│  │    /changes             → Recent plan changes feed   │   │
│  │                                                      │   │
│  │  API Routes (Workers):                               │   │
│  │    /api/ships           → Ship listings              │   │
│  │    /api/ships/[id]      → Ship + decks               │   │
│  │    /api/decks/[id]/versions → Plan version history   │   │
│  │    /api/compare         → Side-by-side data          │   │
│  └───────────────┬──────────────────────────────────────┘   │
│                  │                                           │
│        ┌─────────┴────────┐                                 │
│        │                  │                                  │
│        ▼                  ▼                                  │
│  ┌──────────┐    ┌────────────────┐                          │
│  │Cloudflare│    │  Cloudflare R2  │                         │
│  │    D1    │    │  (Image Store)  │                         │
│  │(Metadata)│    │                │                          │
│  └──────────┘    └────────────────┘                          │
└─────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────┐
│                   Scraping Infrastructure                    │
│                    (Internal / Cron)                         │
│                                                             │
│  ┌─────────────────┐     ┌──────────────────┐              │
│  │   Crawl4AI       │     │    Firecrawl      │             │
│  │ 10.0.0.10:11235  │     │ 10.0.1.66:3002    │             │
│  │                 │     │                  │              │
│  │ JS-heavy pages  │     │ Site discovery   │              │
│  │ Dynamic content │     │ Full crawls      │              │
│  └────────┬────────┘     └────────┬─────────┘              │
│           │                       │                         │
│           └──────────┬────────────┘                         │
│                      │                                       │
│                      ▼                                       │
│           ┌──────────────────────┐                           │
│           │  Scraper Worker       │                          │
│           │  (Cloudflare Worker   │                          │
│           │   or external script) │                          │
│           │                      │                           │
│           │  1. Crawl cruise line │                          │
│           │  2. Extract image URLs│                          │
│           │  3. Download images   │                          │
│           │  4. Hash dedup check  │                          │
│           │  5. Upload to R2      │                          │
│           │  6. Update D1         │                          │
│           └──────────────────────┘                           │
└─────────────────────────────────────────────────────────────┘
```

---

## Components

### 1. SvelteKit Frontend

**Hosted on:** Cloudflare Pages  
**Adapter:** `@sveltejs/adapter-cloudflare`  
**Runtime:** Cloudflare Workers (V8 isolates, not Node.js)

The SvelteKit app handles both server-side rendering (for SEO and first-load performance) and client-side navigation.

**Key architectural choices:**
- **SSR for listing pages** — ship listings and deck metadata are rendered server-side for fast initial load and SEO
- **CSR for the viewer** — the zoom/pan deck plan viewer is fully client-side (canvas/DOM manipulation)
- **`+page.server.ts` load functions** — fetch data from D1 via the `platform.env.DB` binding on the server
- **No backend server needed** — Workers handle all API routes directly

#### Route Structure

```
src/routes/
├── +layout.svelte          # Global nav + footer
├── +page.svelte            # Homepage hero
├── ships/
│   ├── +page.svelte        # Cruise line grid
│   ├── +page.server.ts     # D1: query all cruise_lines + ship counts
│   └── [shipId]/
│       ├── +page.svelte    # Ship + deck selector
│       ├── +page.server.ts # D1: query ship + decks with plan status
│       └── [deckId]/
│           ├── +page.svelte        # Plan viewer (image + zoom/pan)
│           └── +page.server.ts     # D1: query deck plan versions
└── compare/
    ├── +page.svelte        # Side-by-side comparison UI
    └── api/
        └── +server.ts      # JSON API for comparison data
```

---

### 2. Cloudflare D1 (Metadata Database)

**Technology:** SQLite-compatible, Cloudflare-managed  
**Access:** Via `platform.env.DB` binding in Workers/SvelteKit server functions

D1 stores all structured metadata:
- Cruise line and ship catalog
- Deck definitions per ship
- Plan version history (with temporal validity ranges)
- Scrape job audit log
- Future: extracted cabin data

**Why D1 instead of a traditional database?**
- Zero latency from Cloudflare Workers (same edge network)
- No connection pooling concerns (SQLite, not a connection-per-request DB)
- Built-in migrations support via Wrangler
- Cost-effective at scale (first 5M reads/day free)
- SQLite's simplicity suits this read-heavy, rarely-written dataset

**Limitation:** D1 is best for read-heavy workloads. The scraping pipeline (heavy writes) runs as a separate background process and batches inserts. The public-facing app is almost entirely reads.

---

### 3. Cloudflare R2 (Image Storage)

**Technology:** S3-compatible object storage  
**Access:** Via `platform.env.DECK_IMAGES` binding

R2 stores all deck plan images and thumbnails. Images are served via a **public R2 bucket URL** (or a custom domain), not proxied through the Worker, to avoid egress costs.

**Bucket structure:**
```
cruise-deck-plan-images/
└── {cruise-line}/{ship-slug}/decks/{deck-number}/{YYYY-MM-DD}/
    ├── plan.png      (original, can be 1–5MB)
    └── thumb.webp   (400px wide, ~20–50KB)
```

**Why R2 for images?**
- Zero egress fees (unlike AWS S3)
- S3-compatible API (easy tooling)
- Cloudflare CDN in front automatically (fast global delivery)
- Cost scales linearly: ~$0.015/GB storage

---

### 4. Scraping Infrastructure

**Crawl4AI** (`http://10.0.0.10:11235`) — handles JavaScript-rendered pages:
- Ships with React/Vue deck plan explorers
- Pages that require clicking to expand deck sections
- Cookie consent handling

**Firecrawl** (`http://10.0.1.66:3002`) — handles site-wide discovery:
- Crawling cruise line sitemaps to find all ship URLs
- Batch extraction of deck plan page URLs
- Structured data extraction from listing pages

**Scraper Worker:**
- Can run as a Cloudflare Worker (cron trigger) or an external Python script
- Connects to Crawl4AI/Firecrawl APIs
- Downloads images, computes SHA-256 hash
- Checks D1 for existing hash (deduplication)
- Uploads to R2 with metadata
- Inserts/updates D1 records

---

## Data Flow

### User Views a Deck Plan

```
Browser
  → GET /ships/wonder-of-the-seas/deck-14
  → Cloudflare Pages (Worker)
    → +page.server.ts load()
      → D1 query: SELECT decks + latest plan version
      → Returns: image_key, valid_from, other versions list
  → SvelteKit renders HTML (SSR)
  → Browser receives page
  → JS hydrates interactive viewer
  → User pans/zooms: pure client-side DOM manipulation
  → Image src: R2 public URL (served from Cloudflare CDN, not Worker)
```

### Scraper Detects a New Plan Version

```
Cron trigger (weekly)
  → Scraper Worker starts
    → Records scrape_job row in D1 (status: running)
    → Calls Firecrawl to get deck plan URLs for target ship
    → For each deck URL:
        → Calls Crawl4AI to extract image src
        → Downloads image bytes
        → Computes SHA-256 hash
        → Queries D1: SELECT * FROM deck_plan_versions WHERE image_hash = ?
        → If NO match (new version detected):
            → Upload to R2: {cruise-line}/{ship}/{deck}/{date}/plan.png
            → Generate thumbnail, upload to R2 as thumb.webp
            → D1: UPDATE old version SET valid_until = today, is_current = 0
            → D1: INSERT new deck_plan_version row
        → If match (unchanged): skip
    → D1: UPDATE scrape_jobs SET status = 'completed', new_versions_found = N
```

---

## Deployment Architecture

```
GitHub (dylanl321/cruise-deck-plans)
  │
  └── Push to main
        │
        ▼
  Cloudflare Pages Build
    - pnpm install
    - pnpm build (vite build)
    - Output: .svelte-kit/cloudflare/
        │
        ▼
  Cloudflare Pages Deploy
    - Static assets → Cloudflare CDN
    - Workers functions → Worker deployment
    - D1 binding: cruise-deck-plans-db
    - R2 binding: cruise-deck-plan-images
```

---

## Security Considerations

1. **No authentication required** for browsing (public read-only app)
2. **D1 is only accessible server-side** — never exposed to the browser directly
3. **R2 images** — served via public URL; no sensitive data in images
4. **Scraper API keys** — `CRAWL4AI_URL` and `FIRECRAWL_URL` are internal network addresses, not exposed to the frontend
5. **CORS** — R2 bucket configured to allow `GET` from the app domain
6. **Content Security Policy** — add CSP headers to prevent XSS, allow R2 image URLs

---

## Performance Targets

| Metric | Target |
|--------|--------|
| Time to First Byte (TTFB) | < 100ms (edge SSR) |
| Largest Contentful Paint (LCP) | < 1.5s |
| Deck plan image load | < 500ms (R2 + CDN) |
| D1 query time | < 20ms (edge-local) |
| Thumbnail size | < 50KB (WebP) |

---

## Scalability Notes

- **D1 reads** are free up to 5M/day; well within needs for this app
- **R2 storage** scales linearly; estimated 100K+ deck plan images at ~500KB avg = ~50GB = ~$0.75/month
- **Workers CPU** — deck plan pages are fast (1 D1 query, 1 R2 image URL), well within 10ms CPU limit
- **Scraping** runs infrequently and off-peak; no scalability concerns

---

## Future Architecture Additions

1. **Image Analysis Worker** — runs after each new plan version is stored; uses computer vision to extract cabin bounding boxes and numbers, populates the `cabins` table
2. **Change Diff API** — compares two `deck_plan_versions` at the pixel or cabin level to generate a structured change report
3. **Vectorize (AI Search)** — embed deck plan images to enable "find ships with similar deck layouts"
4. **KV for caching** — cache the top N most-viewed deck plans in Cloudflare KV for sub-millisecond repeated loads
5. **Notifications** — allow users to subscribe to changes on specific ships (Cloudflare Queues + Email Workers)
