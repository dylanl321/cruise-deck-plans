<script lang="ts">
	import { page } from '$app/stores';
	import type { Ship, Deck } from '$lib/types';

	const shipId = $derived($page.params.shipId);

	// Placeholder ship data — will come from D1 via +page.server.ts
	const ship: Ship = {
		id: shipId,
		cruiseLineId: 'royal-caribbean',
		name: 'Wonder of the Seas',
		slug: shipId,
		imoNumber: '9838424',
		yearBuilt: 2022,
		grossTonnage: 236857,
		passengerCapacity: 6988,
		numberOfDecks: 18,
		imageUrl: null,
		createdAt: '2024-01-01',
		updatedAt: '2024-01-01'
	};

	// Placeholder deck data
	const decks: Deck[] = Array.from({ length: 18 }, (_, i) => ({
		id: `deck-${i + 1}`,
		shipId: shipId,
		deckNumber: i + 1,
		deckName: `Deck ${i + 1}`,
		description: i === 0 ? 'Main Pool Deck' : i === 1 ? 'Promenade Deck' : null,
		hasPlans: Math.random() > 0.2,
		createdAt: '2024-01-01',
		updatedAt: '2024-01-01'
	}));

	const planVersionDates = ['2022-03-01', '2023-11-15', '2024-06-20'];
</script>

<svelte:head>
	<title>{ship.name} — DeckPlans</title>
</svelte:head>

<div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-10">
	<!-- Breadcrumb -->
	<nav class="text-sm text-slate-500 mb-6">
		<a href="/" class="hover:text-slate-300">Home</a>
		<span class="mx-2">/</span>
		<a href="/ships" class="hover:text-slate-300">Ships</a>
		<span class="mx-2">/</span>
		<span class="text-slate-300">{ship.name}</span>
	</nav>

	<!-- Ship Header -->
	<div class="bg-slate-900 border border-slate-800 rounded-2xl p-6 sm:p-8 mb-8">
		<div class="flex flex-col sm:flex-row sm:items-start gap-6">
			<!-- Ship image placeholder -->
			<div class="w-full sm:w-64 h-36 bg-slate-800 rounded-xl flex items-center justify-center text-4xl shrink-0">
				🚢
			</div>
			<div class="flex-1">
				<div class="flex items-center gap-3 mb-2">
					<h1 class="text-2xl sm:text-3xl font-bold text-white">{ship.name}</h1>
				</div>
				<div class="grid grid-cols-2 sm:grid-cols-4 gap-4 mt-4">
					<div>
						<p class="text-xs text-slate-500 uppercase tracking-wide">Built</p>
						<p class="text-white font-medium">{ship.yearBuilt ?? '—'}</p>
					</div>
					<div>
						<p class="text-xs text-slate-500 uppercase tracking-wide">Gross Tonnage</p>
						<p class="text-white font-medium">{ship.grossTonnage?.toLocaleString() ?? '—'} GT</p>
					</div>
					<div>
						<p class="text-xs text-slate-500 uppercase tracking-wide">Passengers</p>
						<p class="text-white font-medium">{ship.passengerCapacity?.toLocaleString() ?? '—'}</p>
					</div>
					<div>
						<p class="text-xs text-slate-500 uppercase tracking-wide">Decks</p>
						<p class="text-white font-medium">{ship.numberOfDecks ?? decks.length}</p>
					</div>
				</div>

				<!-- Plan version selector -->
				<div class="mt-5 flex items-center gap-3">
					<span class="text-xs text-slate-400">Plan version:</span>
					<div class="flex gap-2 flex-wrap">
						{#each planVersionDates as date}
							<button class="text-xs bg-slate-800 hover:bg-sky-900 border border-slate-700 hover:border-sky-600 text-slate-300 hover:text-sky-300 px-3 py-1 rounded-full transition-colors">
								{new Date(date).toLocaleDateString('en-US', { year: 'numeric', month: 'short' })}
							</button>
						{/each}
					</div>
				</div>
			</div>
		</div>
	</div>

	<!-- Deck Selector -->
	<h2 class="text-xl font-semibold text-white mb-4">Select a Deck</h2>
	<div class="grid grid-cols-3 sm:grid-cols-6 lg:grid-cols-9 gap-3">
		{#each decks.slice().reverse() as deck}
			{#if deck.hasPlans}
				<a
					href="/ships/{shipId}/{deck.id}"
					class="group bg-slate-900 border border-slate-800 hover:border-sky-600 rounded-xl p-3 text-center transition-all hover:bg-slate-800"
				>
					<div class="text-lg font-bold text-white group-hover:text-sky-300 transition-colors">
						{deck.deckNumber}
					</div>
					<div class="text-xs text-slate-500 mt-0.5 truncate">
						{deck.deckName}
					</div>
				</a>
			{:else}
				<div class="bg-slate-900/50 border border-slate-800/50 rounded-xl p-3 text-center opacity-40 cursor-not-allowed">
					<div class="text-lg font-bold text-slate-600">{deck.deckNumber}</div>
					<div class="text-xs text-slate-600 mt-0.5">No plan</div>
				</div>
			{/if}
		{/each}
	</div>
</div>
