# Cruise Deck Plans

> **The definitive archive of cruise ship deck plans — every ship, every version, every change.**

Browse deck layouts for hundreds of cruise ships across all major cruise lines. Track cabin number changes, category shifts, and layout redesigns that happen when ships go into dry dock. Compare "before and after" deck plans side-by-side.

---

## ✨ Features

- **Browse by cruise line → ship → deck** — hierarchical navigation across the entire fleet
- **Version history** — each scrape snapshot is stored; nothing is overwritten
- **Side-by-side comparison** — compare deck plans from different dates to spot exactly what changed
- **Change tracking** — detect cabin renumbering, category changes, and layout alterations after refurbishments
- **Zoom & pan viewer** — interactive deck plan viewer with mouse wheel zoom and drag pan, touch-friendly
- **Color-coded cabin categories** — inside, oceanview, balcony, suite overlays

## 🛠 Tech Stack

| Layer | Technology |
|-------|-----------|
| Framework | [SvelteKit 2](https://kit.svelte.dev) with [Svelte 5](https://svelte.dev) (runes) |
| Styling | [Tailwind CSS 4](https://tailwindcss.com) |
| Hosting | [Cloudflare Pages](https://pages.cloudflare.com) |
| Database | [Cloudflare D1](https://developers.cloudflare.com/d1/) (SQLite at edge) |
| Image Storage | [Cloudflare R2](https://developers.cloudflare.com/r2/) |
| Scraping | [Crawl4AI](https://crawl4ai.com) + [Firecrawl](https://firecrawl.dev) |
| Runtime | Cloudflare Workers (via `@sveltejs/adapter-cloudflare`) |

---

## 📁 Project Structure

```
cruise-deck-plans/
├── src/
│   ├── app.html              # HTML shell
│   ├── app.css               # Tailwind entry
│   ├── app.d.ts              # Cloudflare platform types
│   ├── lib/
│   │   └── types.ts          # TypeScript interfaces
│   └── routes/
│       ├── +layout.svelte    # Nav header + footer
│       ├── +page.svelte      # Homepage
│       ├── ships/
│       │   ├── +page.svelte          # Cruise line listing
│       │   └── [shipId]/
│       │       ├── +page.svelte      # Ship detail + deck picker
│       │       └── [deckId]/
│       │           └── +page.svelte  # Deck plan viewer
│       └── compare/
│           └── +page.svelte  # Side-by-side comparison
├── migrations/
│   └── 0001_initial.sql      # D1 schema
├── static/
│   └── favicon.png
├── docs/
│   ├── ARCHITECTURE.md
│   ├── DATA_MODEL.md
│   └── SCRAPING_PLAN.md
├── svelte.config.js
├── vite.config.ts
├── tsconfig.json
├── wrangler.jsonc
└── package.json
```

---

## 🚀 Local Development

### Prerequisites

- [Node.js](https://nodejs.org) 20+
- [pnpm](https://pnpm.io) (recommended) or npm
- [Wrangler CLI](https://developers.cloudflare.com/workers/wrangler/install-and-update/)

### Setup

```bash
# 1. Clone the repo
git clone https://github.com/dylanl321/cruise-deck-plans.git
cd cruise-deck-plans

# 2. Install dependencies
pnpm install

# 3. Create the local D1 database
wrangler d1 create cruise-deck-plans-db
# Copy the database_id output and update wrangler.jsonc

# 4. Apply migrations
wrangler d1 migrations apply cruise-deck-plans-db --local

# 5. Start the dev server
pnpm dev
```

The app runs at **http://localhost:5173**.

### Working with D1 locally

```bash
# Run a query against the local DB
wrangler d1 execute cruise-deck-plans-db --local --command "SELECT * FROM cruise_lines"

# Apply a new migration
wrangler d1 migrations apply cruise-deck-plans-db --local

# Open a local D1 shell
wrangler d1 execute cruise-deck-plans-db --local --interactive
```

### Type Checking

```bash
pnpm check          # one-shot
pnpm check:watch    # watch mode
```

---

## ☁️ Deployment (Cloudflare Pages)

### First-time setup

```bash
# 1. Create the D1 database in production
wrangler d1 create cruise-deck-plans-db
# → Copy the database_id into wrangler.jsonc

# 2. Apply migrations to production
wrangler d1 migrations apply cruise-deck-plans-db

# 3. Create the R2 bucket
wrangler r2 bucket create cruise-deck-plan-images

# 4. Deploy to Pages
wrangler pages deploy .svelte-kit/cloudflare --project-name cruise-deck-plans
```

### Subsequent deploys

Push to the `main` branch — Cloudflare Pages auto-deploys via the connected GitHub repository.

Or manually:

```bash
pnpm build
wrangler pages deploy .svelte-kit/cloudflare
```

### Environment Variables (Cloudflare Dashboard)

No secret environment variables are required for the basic app. The D1 and R2 bindings are declared in `wrangler.jsonc`.

For the scraping workers (separate deployment), set:
- `CRAWL4AI_URL` — `http://10.0.0.10:11235`
- `FIRECRAWL_URL` — `http://10.0.1.66:3002`

---

## 🗄️ Database

Schema is in `migrations/0001_initial.sql`. Main tables:

| Table | Description |
|-------|-------------|
| `cruise_lines` | Cruise line brands (Royal Caribbean, Carnival, etc.) |
| `ships` | Individual ships with metadata |
| `decks` | Decks per ship (number + name) |
| `deck_plan_versions` | Versioned deck plan images with temporal validity |
| `scrape_jobs` | Audit log of scraping runs |
| `cabins` | Individual cabin metadata (populated by image analysis) |

See [docs/DATA_MODEL.md](docs/DATA_MODEL.md) for full documentation.

---

## 🕷️ Data Scraping

Deck plan data is collected via automated scraping of cruise line websites using Crawl4AI and Firecrawl. See [docs/SCRAPING_PLAN.md](docs/SCRAPING_PLAN.md) for the full plan including:

- Target cruise line websites
- Legal considerations
- Technical scraping approach
- Image storage strategy
- Historical tracking & change detection
- Cron schedule

---

## 🏗️ Architecture

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for a full system architecture overview.

---

## 📜 License

MIT — see [LICENSE](LICENSE).

---

*Built with ⚓ by [@dylanl321](https://github.com/dylanl321)*
