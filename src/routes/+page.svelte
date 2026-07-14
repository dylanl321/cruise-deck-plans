<script lang="ts">
	const features = [
		{
			icon: '🗺️',
			title: 'Browse Deck Plans',
			description: 'Explore detailed deck layouts for hundreds of cruise ships across all major cruise lines.'
		},
		{
			icon: '📅',
			title: 'Track Changes Over Time',
			description: 'Ships get refurbished, cabins get renumbered, and layouts change. We track every revision.'
		},
		{
			icon: '🔍',
			title: 'Side-by-Side Compare',
			description: 'Compare deck plans from different years to see exactly what changed after a dry dock.'
		},
		{
			icon: '🏷️',
			title: 'Cabin Categories',
			description: 'Color-coded cabin categories — inside, oceanview, balcony, suite — across all deck plans.'
		}
	];

	const cruiseLines = [
		{ name: 'Royal Caribbean', slug: 'royal-caribbean', ships: 28 },
		{ name: 'Carnival', slug: 'carnival', ships: 24 },
		{ name: 'Norwegian (NCL)', slug: 'ncl', ships: 19 },
		{ name: 'Celebrity', slug: 'celebrity', ships: 15 },
		{ name: 'Princess', slug: 'princess', ships: 17 },
		{ name: 'MSC Cruises', slug: 'msc', ships: 22 },
		{ name: 'Disney Cruise Line', slug: 'disney', ships: 6 },
		{ name: 'Holland America', slug: 'holland-america', ships: 11 }
	];
</script>

<svelte:head>
	<title>DeckPlans — Cruise Ship Deck Plan Archive</title>
</svelte:head>

<!-- Hero Section -->
<section class="relative overflow-hidden bg-gradient-to-b from-slate-900 to-slate-950 border-b border-slate-800">
	<!-- Background decoration -->
	<div class="absolute inset-0 opacity-10">
		<div class="absolute top-1/4 left-1/4 w-96 h-96 bg-sky-500 rounded-full blur-3xl"></div>
		<div class="absolute bottom-1/4 right-1/4 w-64 h-64 bg-blue-600 rounded-full blur-3xl"></div>
	</div>

	<div class="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-24 sm:py-32 text-center">
		<div class="inline-flex items-center gap-2 bg-sky-500/10 border border-sky-500/20 rounded-full px-4 py-1.5 text-sky-400 text-sm font-medium mb-8">
			<span>⚓</span>
			<span>The definitive cruise ship deck plan archive</span>
		</div>

		<h1 class="text-4xl sm:text-6xl font-bold text-white tracking-tight mb-6">
			Every Deck Plan,<br />
			<span class="text-transparent bg-clip-text bg-gradient-to-r from-sky-400 to-blue-500">Every Version</span>
		</h1>

		<p class="text-lg sm:text-xl text-slate-400 max-w-2xl mx-auto mb-10">
			Browse deck plans for every major cruise ship. Track cabin layout changes after refurbishments.
			Compare plans from different years side-by-side.
		</p>

		<div class="flex flex-col sm:flex-row gap-4 justify-center">
			<a href="/ships" class="inline-flex items-center justify-center gap-2 bg-sky-500 hover:bg-sky-400 text-white font-semibold px-8 py-3.5 rounded-xl transition-colors shadow-lg shadow-sky-500/20">
				Browse Ships
				<svg class="w-5 h-5" fill="none" viewBox="0 0 24 24" stroke-width="2" stroke="currentColor">
					<path stroke-linecap="round" stroke-linejoin="round" d="M13.5 4.5 21 12m0 0-7.5 7.5M21 12H3" />
				</svg>
			</a>
			<a href="/compare" class="inline-flex items-center justify-center gap-2 bg-slate-800 hover:bg-slate-700 text-slate-100 font-semibold px-8 py-3.5 rounded-xl transition-colors border border-slate-700">
				Compare Versions
			</a>
		</div>
	</div>
</section>

<!-- Features Grid -->
<section class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-20">
	<h2 class="text-2xl font-bold text-center text-white mb-12">Why DeckPlans?</h2>
	<div class="grid sm:grid-cols-2 lg:grid-cols-4 gap-6">
		{#each features as feature}
			<div class="bg-slate-900 border border-slate-800 rounded-xl p-6 hover:border-slate-700 transition-colors">
				<div class="text-3xl mb-4">{feature.icon}</div>
				<h3 class="font-semibold text-white mb-2">{feature.title}</h3>
				<p class="text-sm text-slate-400 leading-relaxed">{feature.description}</p>
			</div>
		{/each}
	</div>
</section>

<!-- Cruise Lines Section -->
<section class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 pb-20">
	<div class="flex items-center justify-between mb-8">
		<h2 class="text-2xl font-bold text-white">Browse by Cruise Line</h2>
		<a href="/ships" class="text-sm text-sky-400 hover:text-sky-300 transition-colors">View all →</a>
	</div>
	<div class="grid sm:grid-cols-2 lg:grid-cols-4 gap-4">
		{#each cruiseLines as line}
			<a
				href="/ships?line={line.slug}"
				class="group bg-slate-900 border border-slate-800 hover:border-sky-800 rounded-xl p-5 transition-all hover:bg-slate-900/80"
			>
				<div class="flex items-center justify-between">
					<div>
						<h3 class="font-semibold text-white group-hover:text-sky-300 transition-colors">{line.name}</h3>
						<p class="text-xs text-slate-500 mt-1">{line.ships} ships</p>
					</div>
					<svg class="w-5 h-5 text-slate-600 group-hover:text-sky-500 transition-colors" fill="none" viewBox="0 0 24 24" stroke-width="1.5" stroke="currentColor">
						<path stroke-linecap="round" stroke-linejoin="round" d="m8.25 4.5 7.5 7.5-7.5 7.5" />
					</svg>
				</div>
			</a>
		{/each}
	</div>
</section>

<!-- Recent Changes Banner -->
<section class="bg-slate-900 border-t border-b border-slate-800">
	<div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-12">
		<div class="flex flex-col sm:flex-row items-start sm:items-center gap-6">
			<div class="flex-1">
				<h2 class="text-xl font-bold text-white mb-2">Track Ship Refurbishments</h2>
				<p class="text-slate-400 text-sm">
					When a ship comes out of dry dock, cabin numbers change, categories shift, and sometimes entire decks are redesigned.
					DeckPlans archives each version so you can see exactly what changed.
				</p>
			</div>
			<a href="/changes" class="shrink-0 inline-flex items-center gap-2 bg-slate-800 hover:bg-slate-700 border border-slate-700 text-slate-200 font-medium px-5 py-2.5 rounded-lg transition-colors text-sm">
				View Recent Changes
			</a>
		</div>
	</div>
</section>
