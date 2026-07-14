<script lang="ts">
	import type { CruiseLine } from '$lib/types';

	// Placeholder data — will be replaced with D1 database queries
	const cruiseLines: CruiseLine[] = [
		{ id: 'royal-caribbean', name: 'Royal Caribbean', slug: 'royal-caribbean', logoUrl: null, websiteUrl: 'https://www.royalcaribbean.com', createdAt: '2024-01-01', updatedAt: '2024-01-01' },
		{ id: 'carnival', name: 'Carnival', slug: 'carnival', logoUrl: null, websiteUrl: 'https://www.carnival.com', createdAt: '2024-01-01', updatedAt: '2024-01-01' },
		{ id: 'ncl', name: 'Norwegian (NCL)', slug: 'ncl', logoUrl: null, websiteUrl: 'https://www.ncl.com', createdAt: '2024-01-01', updatedAt: '2024-01-01' },
		{ id: 'celebrity', name: 'Celebrity Cruises', slug: 'celebrity', logoUrl: null, websiteUrl: 'https://www.celebritycruises.com', createdAt: '2024-01-01', updatedAt: '2024-01-01' },
		{ id: 'princess', name: 'Princess Cruises', slug: 'princess', logoUrl: null, websiteUrl: 'https://www.princess.com', createdAt: '2024-01-01', updatedAt: '2024-01-01' },
		{ id: 'msc', name: 'MSC Cruises', slug: 'msc', logoUrl: null, websiteUrl: 'https://www.msccruises.com', createdAt: '2024-01-01', updatedAt: '2024-01-01' },
		{ id: 'disney', name: 'Disney Cruise Line', slug: 'disney', logoUrl: null, websiteUrl: 'https://www.disneycruise.disney.go.com', createdAt: '2024-01-01', updatedAt: '2024-01-01' },
		{ id: 'holland-america', name: 'Holland America Line', slug: 'holland-america', logoUrl: null, websiteUrl: 'https://www.hollandamerica.com', createdAt: '2024-01-01', updatedAt: '2024-01-01' }
	];

	// Placeholder ship counts per line
	const shipCounts: Record<string, number> = {
		'royal-caribbean': 28,
		'carnival': 24,
		'ncl': 19,
		'celebrity': 15,
		'princess': 17,
		'msc': 22,
		'disney': 6,
		'holland-america': 11
	};

	let searchQuery = $state('');
	let selectedLine = $state('');

	const filteredLines = $derived(
		cruiseLines.filter(line =>
			line.name.toLowerCase().includes(searchQuery.toLowerCase())
		)
	);
</script>

<svelte:head>
	<title>Browse Ships — DeckPlans</title>
</svelte:head>

<div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-10">
	<!-- Page Header -->
	<div class="mb-8">
		<nav class="text-sm text-slate-500 mb-3">
			<a href="/" class="hover:text-slate-300">Home</a>
			<span class="mx-2">/</span>
			<span class="text-slate-300">Ships</span>
		</nav>
		<h1 class="text-3xl font-bold text-white">Browse Ships</h1>
		<p class="text-slate-400 mt-2">Select a cruise line to browse its fleet and deck plans.</p>
	</div>

	<!-- Search -->
	<div class="mb-8">
		<div class="relative max-w-md">
			<svg class="absolute left-3 top-1/2 -translate-y-1/2 w-5 h-5 text-slate-400" fill="none" viewBox="0 0 24 24" stroke-width="1.5" stroke="currentColor">
				<path stroke-linecap="round" stroke-linejoin="round" d="m21 21-5.197-5.197m0 0A7.5 7.5 0 1 0 5.196 15.803a7.5 7.5 0 0 0 10.607 0Z" />
			</svg>
			<input
				type="search"
				placeholder="Search cruise lines or ships..."
				bind:value={searchQuery}
				class="w-full bg-slate-800 border border-slate-700 rounded-xl pl-10 pr-4 py-2.5 text-slate-200 placeholder-slate-500 focus:outline-none focus:border-sky-500 focus:ring-1 focus:ring-sky-500 transition-colors"
			/>
		</div>
	</div>

	<!-- Cruise Lines Grid -->
	<div class="grid sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 gap-4">
		{#each filteredLines as line}
			<a
				href="/ships/{line.slug}"
				class="group bg-slate-900 border border-slate-800 hover:border-sky-700 rounded-xl p-6 transition-all hover:shadow-lg hover:shadow-sky-900/20"
			>
				<!-- Logo placeholder -->
				<div class="w-12 h-12 bg-slate-800 group-hover:bg-slate-700 rounded-lg flex items-center justify-center text-2xl mb-4 transition-colors">
					🚢
				</div>
				<h2 class="font-semibold text-white group-hover:text-sky-300 transition-colors mb-1">
					{line.name}
				</h2>
				<p class="text-xs text-slate-500">
					{shipCounts[line.slug] ?? 0} ships archived
				</p>
				<div class="mt-4 flex items-center text-xs text-sky-500 group-hover:text-sky-400 transition-colors font-medium">
					<span>Browse fleet</span>
					<svg class="w-4 h-4 ml-1 group-hover:translate-x-0.5 transition-transform" fill="none" viewBox="0 0 24 24" stroke-width="2" stroke="currentColor">
						<path stroke-linecap="round" stroke-linejoin="round" d="M13.5 4.5 21 12m0 0-7.5 7.5M21 12H3" />
					</svg>
				</div>
			</a>
		{/each}
	</div>

	{#if filteredLines.length === 0}
		<div class="text-center py-20 text-slate-500">
			<p class="text-lg">No cruise lines match "{searchQuery}"</p>
			<button onclick={() => searchQuery = ''} class="mt-4 text-sky-400 hover:text-sky-300 text-sm">Clear search</button>
		</div>
	{/if}
</div>
