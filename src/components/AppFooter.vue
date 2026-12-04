<template>
  <div class="app-footer">{{ envLabel }} · {{ buildLabel }}</div>
</template>

<script setup lang="ts">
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
  bottom: 0;
  z-index: 1000;
  padding: 1px 8px calc(1px + env(safe-area-inset-bottom));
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
</style>
