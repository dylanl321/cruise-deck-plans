/**
 * Core TypeScript interfaces for the Cruise Deck Plans application.
 * These mirror the D1 database schema defined in migrations/0001_initial.sql
 */

// ─── Cruise Line ────────────────────────────────────────────────────────────

export interface CruiseLine {
	id: string;
	name: string;
	slug: string;
	/** URL to cruise line logo image (stored in R2) */
	logoUrl: string | null;
	websiteUrl: string | null;
	createdAt: string;
	updatedAt: string;
}

// ─── Ship ────────────────────────────────────────────────────────────────────

export interface Ship {
	id: string;
	cruiseLineId: string;
	name: string;
	slug: string;
	/** IMO ship identification number */
	imoNumber: string | null;
	yearBuilt: number | null;
	/** Gross tonnage in GT */
	grossTonnage: number | null;
	passengerCapacity: number | null;
	numberOfDecks: number | null;
	/** Hero/profile image URL (stored in R2) */
	imageUrl: string | null;
	createdAt: string;
	updatedAt: string;
}

export interface ShipWithCruiseLine extends Ship {
	cruiseLine: CruiseLine;
}

// ─── Deck ─────────────────────────────────────────────────────────────────────

export interface Deck {
	id: string;
	shipId: string;
	/** Physical deck number (1 = lowest) */
	deckNumber: number;
	/** Common name for the deck (e.g., "Promenade Deck", "Lido Deck") */
	deckName: string;
	description: string | null;
	/** Whether any deck plan images exist for this deck */
	hasPlans: boolean;
	createdAt: string;
	updatedAt: string;
}

// ─── Deck Plan Version ────────────────────────────────────────────────────────

/**
 * A specific version of a deck plan image.
 * A deck may have many versions over time as the ship is refurbished.
 */
export interface DeckPlanVersion {
	id: string;
	deckId: string;
	/** ISO date string of when this version was valid from */
	validFrom: string;
	/** ISO date string of when this version was superseded (null = current) */
	validUntil: string | null;
	/** R2 object key for the full-resolution plan image */
	imageKey: string;
	/** R2 object key for thumbnail version */
	thumbnailKey: string | null;
	/** Original source URL the image was scraped from */
	sourceUrl: string | null;
	/** Hash of the image file for change detection */
	imageHash: string | null;
	/** Image format: 'png', 'jpg', 'svg', 'webp' */
	imageFormat: 'png' | 'jpg' | 'svg' | 'webp' | null;
	/** Width in pixels (null for SVG) */
	imageWidth: number | null;
	/** Height in pixels (null for SVG) */
	imageHeight: number | null;
	/** Human-readable label for this version */
	label: string | null;
	/** Notes about what changed in this version */
	changeNotes: string | null;
	/** Whether this is the most recent/canonical version */
	isCurrent: boolean;
	createdAt: string;
	updatedAt: string;
}

export interface DeckWithLatestPlan extends Deck {
	latestPlan: DeckPlanVersion | null;
}

// ─── Scrape Job ───────────────────────────────────────────────────────────────

export type ScrapeStatus = 'pending' | 'running' | 'completed' | 'failed' | 'skipped';

export interface ScrapeJob {
	id: string;
	/** Which cruise line this job targets */
	cruiseLineId: string | null;
	/** Which ship (optional — null = scrape entire cruise line) */
	shipId: string | null;
	status: ScrapeStatus;
	/** Crawl4AI or Firecrawl */
	scraperEngine: 'crawl4ai' | 'firecrawl' | null;
	startedAt: string | null;
	completedAt: string | null;
	/** Number of new plan versions found */
	newVersionsFound: number;
	/** Error message if status = 'failed' */
	errorMessage: string | null;
	createdAt: string;
}

// ─── Cabin (future) ───────────────────────────────────────────────────────────

/**
 * Individual cabin metadata extracted from deck plans.
 * Populated by the image analysis pipeline (future feature).
 */
export interface Cabin {
	id: string;
	deckId: string;
	deckPlanVersionId: string;
	/** Cabin number as printed on the deck plan */
	cabinNumber: string;
	/**
	 * Category: inside, oceanview, balcony, suite, studio, etc.
	 * Normalized across cruise lines.
	 */
	category: 'inside' | 'oceanview' | 'balcony' | 'mini-suite' | 'suite' | 'studio' | 'other';
	/** Hex color as it appears on the source deck plan */
	colorHex: string | null;
	/** Bounding box in the plan image (normalized 0–1) */
	boundingBoxX: number | null;
	boundingBoxY: number | null;
	boundingBoxW: number | null;
	boundingBoxH: number | null;
	createdAt: string;
}

// ─── API Response Types ───────────────────────────────────────────────────────

export interface ApiResponse<T> {
	data: T;
	error: null;
}

export interface ApiError {
	data: null;
	error: {
		message: string;
		code: string;
	};
}

export type ApiResult<T> = ApiResponse<T> | ApiError;

// ─── UI Helper Types ──────────────────────────────────────────────────────────

export interface CompareSelection {
	shipId: string;
	deckId: string;
	versionId: string;
}

export interface ViewerState {
	scale: number;
	translateX: number;
	translateY: number;
}
