<script lang="ts">
	import '../app.css';

	let { children } = $props();
</script>

<div class="min-h-screen bg-slate-950 text-slate-100 flex flex-col">
	<!-- Navigation Header -->
	<header class="bg-slate-900 border-b border-slate-800 sticky top-0 z-50">
		<nav class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
			<div class="flex items-center justify-between h-16">
				<!-- Logo / Brand -->
				<a href="/" class="flex items-center gap-3 group">
					<div class="w-9 h-9 bg-sky-500 rounded-lg flex items-center justify-center text-white font-bold text-lg shadow-lg group-hover:bg-sky-400 transition-colors">
						⚓
					</div>
					<span class="font-semibold text-lg tracking-tight text-slate-100 group-hover:text-white transition-colors">
						DeckPlans
					</span>
				</a>

				<!-- Nav Links -->
				<div class="hidden sm:flex items-center gap-1">
					<a href="/ships" class="px-4 py-2 rounded-md text-sm font-medium text-slate-300 hover:text-white hover:bg-slate-800 transition-colors">
						Ships
					</a>
					<a href="/compare" class="px-4 py-2 rounded-md text-sm font-medium text-slate-300 hover:text-white hover:bg-slate-800 transition-colors">
						Compare
					</a>
					<a href="/changes" class="px-4 py-2 rounded-md text-sm font-medium text-slate-300 hover:text-white hover:bg-slate-800 transition-colors">
						Changes
					</a>
				</div>

				<!-- Mobile menu button (placeholder) -->
				<button class="sm:hidden p-2 rounded-md text-slate-400 hover:text-white hover:bg-slate-800 transition-colors" aria-label="Open menu">
					<svg class="w-6 h-6" fill="none" viewBox="0 0 24 24" stroke-width="1.5" stroke="currentColor">
						<path stroke-linecap="round" stroke-linejoin="round" d="M3.75 6.75h16.5M3.75 12h16.5m-16.5 5.25h16.5" />
					</svg>
				</button>
			</div>
		</nav>
	</header>

	<!-- Main content -->
	<main class="flex-1">
		{@render children()}
	</main>

	<!-- Footer -->
	<footer class="bg-slate-900 border-t border-slate-800 py-8 mt-auto">
		<div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
			<div class="flex flex-col sm:flex-row items-center justify-between gap-4 text-sm text-slate-500">
				<p>© {new Date().getFullYear()} DeckPlans — Cruise Ship Deck Plan Archive</p>
				<div class="flex gap-6">
					<a href="/about" class="hover:text-slate-300 transition-colors">About</a>
					<a href="https://github.com/dylanl321/cruise-deck-plans" class="hover:text-slate-300 transition-colors">GitHub</a>
				</div>
			</div>
		</div>
	</footer>
</div>
