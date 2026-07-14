<script lang="ts">
	import { page } from '$app/stores';

	// Query params for pre-populating from deck view
	const initialShip = $derived($page.url.searchParams.get('ship') ?? '');
	const initialDeck = $derived($page.url.searchParams.get('deck') ?? '');

	// Comparison state
	let leftShip = $state(initialShip);
	let leftDeck = $state(initialDeck);
	let leftVersion = $state('2024-06-20');

	let rightShip = $state(initialShip);
	let rightDeck = $state(initialDeck);
	let rightVersion = $state('2022-03-01');

	// Placeholder data
	const ships = [
		{ id: 'wonder-of-the-seas', name: 'Wonder of the Seas' },
		{ id: 'icon-of-the-seas', name: 'Icon of the Seas' },
		{ id: 'symphony-of-the-seas', name: 'Symphony of the Seas' },
	];

	const decks = Array.from({ length: 18 }, (_, i) => ({
		id: `deck-${i + 1}`,
		label: `Deck ${i + 1}`
	}));

	const versions = [
		{ value: '2024-06-20', label: 'Jun 2024 (Current)' },
		{ value: '2023-11-15', label: 'Nov 2023 (Post-drydock)' },
		{ value: '2022-03-01', label: 'Mar 2022 (Launch)' },
	];

	let syncPan = $state(true);

	// Diff highlight toggle
	let showDiff = $state(false);
</script>

<svelte:head>
	<title>Compare Deck Plans — DeckPlans</title>
</svelte:head>

<div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
	<!-- Header -->
	<div class="mb-6">
		<nav class="text-sm text-slate-500 mb-3">
			<a href="/" class="hover:text-slate-300">Home</a>
			<span class="mx-2">/</span>
			<span class="text-slate-300">Compare</span>
		</nav>
		<div class="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
			<div>
				<h1 class="text-3xl font-bold text-white">Compare Deck Plans</h1>
				<p class="text-slate-400 mt-1 text-sm">Side-by-side comparison of deck plans from different dates.</p>
			</div>
			<div class="flex items-center gap-3">
				<label class="flex items-center gap-2 text-sm text-slate-400 cursor-pointer">
					<input type="checkbox" bind:checked={syncPan} class="accent-sky-500 w-4 h-4" />
					Sync pan/zoom
				</label>
				<label class="flex items-center gap-2 text-sm text-slate-400 cursor-pointer">
					<input type="checkbox" bind:checked={showDiff} class="accent-amber-500 w-4 h-4" />
					Highlight changes
				</label>
			</div>
		</div>
	</div>

	<!-- Selectors row -->
	<div class="grid grid-cols-1 sm:grid-cols-2 gap-4 mb-6">
		<!-- Left panel selector -->
		<div class="bg-slate-900 border border-slate-800 rounded-xl p-4">
			<h3 class="text-xs font-semibold text-slate-400 uppercase tracking-wide mb-3">Left Panel — "Before"</h3>
			<div class="space-y-3">
				<div>
					<label class="text-xs text-slate-500 block mb-1">Ship</label>
					<select bind:value={leftShip} class="w-full bg-slate-800 border border-slate-700 text-slate-200 text-sm rounded-lg px-3 py-2 focus:outline-none focus:border-sky-500">
						<option value="">Select a ship...</option>
						{#each ships as s}
							<option value={s.id}>{s.name}</option>
						{/each}
					</select>
				</div>
				<div class="grid grid-cols-2 gap-3">
					<div>
						<label class="text-xs text-slate-500 block mb-1">Deck</label>
						<select bind:value={leftDeck} class="w-full bg-slate-800 border border-slate-700 text-slate-200 text-sm rounded-lg px-3 py-2 focus:outline-none focus:border-sky-500">
							<option value="">Deck...</option>
							{#each decks as d}
								<option value={d.id}>{d.label}</option>
							{/each}
						</select>
					</div>
					<div>
						<label class="text-xs text-slate-500 block mb-1">Version</label>
						<select bind:value={leftVersion} class="w-full bg-slate-800 border border-slate-700 text-slate-200 text-sm rounded-lg px-3 py-2 focus:outline-none focus:border-sky-500">
							{#each versions as v}
								<option value={v.value}>{v.label}</option>
							{/each}
						</select>
					</div>
				</div>
			</div>
		</div>

		<!-- Right panel selector -->
		<div class="bg-slate-900 border border-slate-800 rounded-xl p-4">
			<h3 class="text-xs font-semibold text-slate-400 uppercase tracking-wide mb-3">Right Panel — "After"</h3>
			<div class="space-y-3">
				<div>
					<label class="text-xs text-slate-500 block mb-1">Ship</label>
					<select bind:value={rightShip} class="w-full bg-slate-800 border border-slate-700 text-slate-200 text-sm rounded-lg px-3 py-2 focus:outline-none focus:border-sky-500">
						<option value="">Select a ship...</option>
						{#each ships as s}
							<option value={s.id}>{s.name}</option>
						{/each}
					</select>
				</div>
				<div class="grid grid-cols-2 gap-3">
					<div>
						<label class="text-xs text-slate-500 block mb-1">Deck</label>
						<select bind:value={rightDeck} class="w-full bg-slate-800 border border-slate-700 text-slate-200 text-sm rounded-lg px-3 py-2 focus:outline-none focus:border-sky-500">
							<option value="">Deck...</option>
							{#each decks as d}
								<option value={d.id}>{d.label}</option>
							{/each}
						</select>
					</div>
					<div>
						<label class="text-xs text-slate-500 block mb-1">Version</label>
						<select bind:value={rightVersion} class="w-full bg-slate-800 border border-slate-700 text-slate-200 text-sm rounded-lg px-3 py-2 focus:outline-none focus:border-sky-500">
							{#each versions as v}
								<option value={v.value}>{v.label}</option>
							{/each}
						</select>
					</div>
				</div>
			</div>
		</div>
	</div>

	<!-- Comparison viewport -->
	<div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
		{#each [
			{ ship: leftShip, deck: leftDeck, version: leftVersion, label: 'Before' },
			{ ship: rightShip, deck: rightDeck, version: rightVersion, label: 'After' }
		] as panel, i}
			<div class="bg-slate-950 border border-slate-800 rounded-xl overflow-hidden">
				<!-- Panel header -->
				<div class="bg-slate-900 px-4 py-2.5 border-b border-slate-800 flex items-center justify-between">
					<span class="text-xs font-semibold {i === 0 ? 'text-blue-400' : 'text-emerald-400'}">
						{panel.label}
					</span>
					{#if panel.ship && panel.deck}
						<span class="text-xs text-slate-500 capitalize">
							{panel.ship.replace(/-/g, ' ')} · {panel.deck.replace('-', ' ')} ·
							{new Date(panel.version).toLocaleDateString('en-US', { year: 'numeric', month: 'short' })}
						</span>
					{:else}
						<span class="text-xs text-slate-600">Not configured</span>
					{/if}
				</div>

				<!-- Plan viewer area -->
				<div class="h-96 flex items-center justify-center text-slate-600">
					{#if panel.ship && panel.deck}
						<div class="text-center p-8">
							<div class="text-5xl mb-3">🗺️</div>
							<p class="text-sm font-medium text-slate-500">Deck plan image</p>
							<p class="text-xs text-slate-700 mt-1">Will render from R2 storage</p>
						</div>
					{:else}
						<div class="text-center p-8">
							<div class="text-4xl mb-3 opacity-50">📐</div>
							<p class="text-sm">Select a ship and deck above</p>
						</div>
					{/if}
				</div>
			</div>
		{/each}
	</div>

	<!-- Change summary (placeholder) -->
	{#if leftShip && leftDeck && rightShip && rightDeck}
		<div class="mt-6 bg-slate-900 border border-slate-800 rounded-xl p-6">
			<h3 class="font-semibold text-white mb-4">Change Summary</h3>
			<div class="grid sm:grid-cols-3 gap-4 text-sm">
				<div class="bg-slate-800 rounded-lg p-4 text-center">
					<div class="text-2xl font-bold text-amber-400">12</div>
					<div class="text-slate-400 text-xs mt-1">Cabin numbers changed</div>
				</div>
				<div class="bg-slate-800 rounded-lg p-4 text-center">
					<div class="text-2xl font-bold text-emerald-400">3</div>
					<div class="text-slate-400 text-xs mt-1">New cabins added</div>
				</div>
				<div class="bg-slate-800 rounded-lg p-4 text-center">
					<div class="text-2xl font-bold text-rose-400">1</div>
					<div class="text-slate-400 text-xs mt-1">Cabins removed</div>
				</div>
			</div>
			<p class="text-xs text-slate-600 mt-4">* Change detection requires image analysis pipeline. Placeholder data shown.</p>
		</div>
	{/if}
</div>
