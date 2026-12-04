<template>
  <div class="app-footer" :class="{ 'app-footer--desktop': isDesktop }">{{ envLabel }} · {{ buildLabel }}</div>
</template>

<script setup lang="ts">
// Same breakpoint/reactivity TabsPage.vue uses to move its own tab bar
// between the bottom (mobile) and top (desktop) slots — reused here so this
// footer flips sides in lockstep and never overlaps the mobile tab bar.
import { useViewport } from '@/composables/useViewport';

const { isDesktop } = useViewport();

// Global const injected at build time by vite.config.ts (see env.d.ts) — the
// same mechanism ProfilePopover/ProfileModal already use for this.
const buildLabel = __APP_BUILD__;

// $GCP_ENV is substituted into this meta tag at container startup by
// docker-entrypoint.sh (see index.html) — in local dev (no container
// entrypoint to run that substitution) the tag still holds its literal,
// unsubstituted "$GCP_ENV" placeholder, so that's treated as unset too.
const rawEnv = document.querySelector('meta[name="app-env"]')?.getAttribute('content')?.trim();
const envLabel = rawEnv && !rawEnv.startsWith('$') ? rawEnv : 'LOCAL';
</script>

<style scoped>
.app-footer {
  position: fixed;
  left: 0;
  right: 0;
  /* Mobile: ion-tab-bar lives in the bottom slot, nominally 60px (see
     ion-tab-bar in theme/variables.css) but its own top border pushes the
     rendered box to ~60.8px — the extra 2px margin clears that instead of
     chasing the exact sub-pixel value. */
  bottom: 62px;
  z-index: 999;
  padding: 1px 8px;
  background: rgba(18, 32, 58, 0.55);
  color: rgba(255, 255, 255, 0.65);
  font-size: 9px;
  line-height: 14px;
  text-align: center;
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
  pointer-events: none;
}

.app-footer--desktop {
  /* Desktop: the tab bar moves to the top slot, so the true bottom edge is
     free again. */
  bottom: 0;
  padding-bottom: calc(1px + env(safe-area-inset-bottom));
}
</style>
