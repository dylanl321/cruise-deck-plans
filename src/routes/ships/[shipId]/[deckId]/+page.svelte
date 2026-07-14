<script lang="ts">
	import { page } from '$app/stores';

	const shipId = $derived($page.params.shipId);
	const deckId = $derived($page.params.deckId);

	// Zoom/pan state
	let scale = $state(1);
	let translateX = $state(0);
	let translateY = $state(0);
	let isDragging = $state(false);
	let dragStartX = $state(0);
	let dragStartY = $state(0);
	let lastTranslateX = $state(0);
	let lastTranslateY = $state(0);

	// Placeholder deck info
	const deckNumber = deckId.replace('deck-', '');
	const planImageUrl: string | null = null; // Will be R2 URL

	// Version history placeholder
	const versions = [
		{ date: '2024-06-20', label: 'Current', isCurrent: true },
		{ date: '2023-11-15', label: 'Post-drydock 2023', isCurrent: false },
		{ date: '2022-03-01', label: 'Launch', isCurrent: false }
	];
	let selectedVersion = $state(versions[0]);

	function handleZoomIn() {
		scale = Math.min(scale * 1.25, 8);
	}

	function handleZoomOut() {
		scale = Math.max(scale / 1.25, 0.25);
	}

	function handleReset() {
		scale = 1;
		translateX = 0;
		translateY = 0;
	}

	function handleWheel(e: WheelEvent) {
		e.preventDefault();
		const delta = e.deltaY > 0 ? 0.9 : 1.1;
		scale = Math.max(0.25, Math.min(8, scale * delta));
	}

	function handleMouseDown(e: MouseEvent) {
		isDragging = true;
		dragStartX = e.clientX - translateX;
		dragStartY = e.clientY - translateY;
	}

	function handleMouseMove(e: MouseEvent) {
		if (!isDragging) return;
		translateX = e.clientX - dragStartX;
		translateY = e.clientY - dragStartY;
	}

	function handleMouseUp() {
		isDragging = false;
	}

	// Touch support
	let lastTouchDist = $state(0);

	function getTouchDist(e: TouchEvent): number {
		if (e.touches.length < 2) return 0;
		const dx = e.touches[0].clientX - e.touches[1].clientX;
		const dy = e.touches[0].clientY - e.touches[1].clientY;
		return Math.sqrt(dx * dx + dy * dy);
	}

	function handleTouchStart(e: TouchEvent) {
		if (e.touches.length === 2) {
			lastTouchDist = getTouchDist(e);
		} else if (e.touches.length === 1) {
			isDragging = true;
			dragStartX = e.touches[0].clientX - translateX;
			dragStartY = e.touches[0].clientY - translateY;
		}
	}

	function handleTouchMove(e: TouchEvent) {
		e.preventDefault();
		if (e.touches.length === 2) {
			const dist = getTouchDist(e);
			if (lastTouchDist > 0) {
				const ratio = dist / lastTouchDist;
				scale = Math.max(0.25, Math.min(8, scale * ratio));
			}
			lastTouchDist = dist;
		} else if (isDragging && e.touches.length === 1) {
			translateX = e.touches[0].clientX - dragStartX;
			translateY = e.touches[0].clientY - dragStartY;
		}
	}

	function handleTouchEnd() {
		isDragging = false;
		lastTouchDist = 0;
	}

	const cabinCategories = [
		{ label: 'Interior', color: 'bg-slate-400', count: 142 },
		{ label: 'Oceanview', color: 'bg-blue-400', count: 89 },
		{ label: 'Balcony', color: 'bg-sky-400', count: 203 },
		{ label: 'Suite', color: 'bg-amber-400', count: 24 },
	];
</script>

<svelte:head>
	<title>Deck {deckNumber} — DeckPlans</title>
</svelte:head>

<div class="flex flex-col h-[calc(100vh-4rem)]">
	<!-- Top toolbar -->
	<div class="bg-slate-900 border-b border-slate-800 px-4 py-2 flex items-center gap-4 flex-wrap">
		<!-- Breadcrumb -->
		<nav class="text-sm text-slate-500 flex items-center gap-1.5 flex-1 min-w-0">
			<a href="/ships" class="hover:text-slate-300 truncate">Ships</a>
			<span>/</span>
			<a href="/ships/{shipId}" class="hover:text-slate-300 truncate capitalize">{shipId.replace(/-/g, ' ')}</a>
			<span>/</span>
			<span class="text-slate-300">Deck {deckNumber}</span>
		</nav>

		<!-- Version selector -->
		<div class="flex items-center gap-2 shrink-0">
			<span class="text-xs text-slate-500">Version:</span>
			<select
				bind:value={selectedVersion}
				class="bg-slate-800 border border-slate-700 text-slate-200 text-xs rounded-lg px-2 py-1 focus:outline-none focus:border-sky-500"
			>
				{#each versions as v}
					<option value={v}>{v.label} ({new Date(v.date).toLocaleDateString('en-US', { year: 'numeric', month: 'short' })})</option>
				{/each}
			</select>
		</div>

		<!-- Compare button -->
		<a
			href="/compare?ship={shipId}&deck={deckId}"
			class="text-xs bg-slate-800 hover:bg-sky-900 border border-slate-700 hover:border-sky-600 text-slate-300 hover:text-sky-300 px-3 py-1.5 rounded-lg transition-colors shrink-0"
		>
			Compare Versions
		</a>
	</div>

	<div class="flex flex-1 overflow-hidden">
		<!-- Deck Plan Viewer -->
		<div
			class="flex-1 bg-slate-950 overflow-hidden relative cursor-grab active:cursor-grabbing select-none"
			role="img"
			aria-label="Deck {deckNumber} plan viewer"
			onwheel={handleWheel}
			onmousedown={handleMouseDown}
			onmousemove={handleMouseMove}
			onmouseup={handleMouseUp}
			onmouseleave={handleMouseUp}
			ontouchstart={handleTouchStart}
			ontouchmove={handleTouchMove}
			ontouchend={handleTouchEnd}
		>
			<!-- Zoom/Pan container -->
			<div
				class="absolute inset-0 flex items-center justify-center"
				style="transform: translate({translateX}px, {translateY}px) scale({scale}); transform-origin: center center; transition: {isDragging ? 'none' : 'transform 0.1s ease-out'};"
			>
				{#if planImageUrl}
					<img
						src={planImageUrl}
						alt="Deck {deckNumber} plan"
						class="max-w-full max-h-full object-contain"
						draggable="false"
					/>
				{:else}
					<!-- Placeholder when no image is loaded -->
					<div class="text-center text-slate-600 p-8">
						<div class="text-6xl mb-4">🗺️</div>
						<p class="text-lg font-medium">Deck {deckNumber} Plan</p>
						<p class="text-sm mt-2">No deck plan image available yet.</p>
						<p class="text-xs mt-1 text-slate-700">Images will be populated via the scraping pipeline.</p>
					</div>
				{/if}
			</div>

			<!-- Zoom controls overlay -->
			<div class="absolute bottom-4 right-4 flex flex-col gap-2">
				<button
					onclick={handleZoomIn}
					class="w-9 h-9 bg-slate-800 hover:bg-slate-700 border border-slate-700 rounded-lg flex items-center justify-center text-slate-300 hover:text-white transition-colors shadow-lg"
					aria-label="Zoom in"
				>
					<svg class="w-4 h-4" fill="none" viewBox="0 0 24 24" stroke-width="2" stroke="currentColor">
						<path stroke-linecap="round" stroke-linejoin="round" d="M12 4.5v15m7.5-7.5h-15" />
					</svg>
				</button>
				<button
					onclick={handleZoomOut}
					class="w-9 h-9 bg-slate-800 hover:bg-slate-700 border border-slate-700 rounded-lg flex items-center justify-center text-slate-300 hover:text-white transition-colors shadow-lg"
					aria-label="Zoom out"
				>
					<svg class="w-4 h-4" fill="none" viewBox="0 0 24 24" stroke-width="2" stroke="currentColor">
						<path stroke-linecap="round" stroke-linejoin="round" d="M19.5 12h-15" />
					</svg>
				</button>
				<button
					onclick={handleReset}
					class="w-9 h-9 bg-slate-800 hover:bg-slate-700 border border-slate-700 rounded-lg flex items-center justify-center text-slate-300 hover:text-white transition-colors shadow-lg"
					aria-label="Reset zoom"
					title="Reset zoom"
				>
					<svg class="w-4 h-4" fill="none" viewBox="0 0 24 24" stroke-width="1.5" stroke="currentColor">
						<path stroke-linecap="round" stroke-linejoin="round" d="M9 9V4.5M9 9H4.5M9 9 3.75 3.75M9 15v4.5M9 15H4.5M9 15l-5.25 5.25M15 9h4.5M15 9V4.5M15 9l5.25-5.25M15 15h4.5M15 15v4.5m0-4.5 5.25 5.25" />
					</svg>
				</button>
			</div>

			<!-- Scale indicator -->
			<div class="absolute bottom-4 left-4 text-xs text-slate-600 bg-slate-900/80 px-2 py-1 rounded">
				{Math.round(scale * 100)}%
			</div>
		</div>

		<!-- Right sidebar: cabin legend + deck nav -->
		<aside class="w-52 bg-slate-900 border-l border-slate-800 flex flex-col overflow-y-auto shrink-0">
			<!-- Cabin legend -->
			<div class="p-4 border-b border-slate-800">
				<h3 class="text-xs font-semibold text-slate-400 uppercase tracking-wide mb-3">Cabin Types</h3>
				<div class="space-y-2">
					{#each cabinCategories as cat}
						<div class="flex items-center justify-between text-xs">
							<div class="flex items-center gap-2">
								<div class="w-3 h-3 rounded-sm {cat.color}"></div>
								<span class="text-slate-300">{cat.label}</span>
							</div>
							<span class="text-slate-500">{cat.count}</span>
						</div>
					{/each}
				</div>
			</div>

			<!-- Deck navigator -->
			<div class="p-4">
				<h3 class="text-xs font-semibold text-slate-400 uppercase tracking-wide mb-3">Jump to Deck</h3>
				<div class="grid grid-cols-3 gap-1.5">
					{#each Array.from({ length: 18 }, (_, i) => 18 - i) as n}
						<a
							href="/ships/{shipId}/deck-{n}"
							class="text-center py-1.5 rounded text-xs font-medium transition-colors
								{deckId === `deck-${n}`
									? 'bg-sky-600 text-white'
									: 'bg-slate-800 text-slate-400 hover:bg-slate-700 hover:text-white'}"
						>
							{n}
						</a>
					{/each}
				</div>
			</div>
		</aside>
	</div>
</div>
