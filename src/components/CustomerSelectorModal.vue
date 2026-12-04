<template>
  <ion-page>
    <ion-header>
      <ion-toolbar>
        <ion-title>Select Customer</ion-title>
        <ion-buttons slot="start">
          <ion-button @click="modalController.dismiss()">
            <ion-icon :icon="closeOutline" slot="icon-only" />
          </ion-button>
        </ion-buttons>
      </ion-toolbar>
      <ion-toolbar>
        <ion-searchbar
          v-model="searchTerm"
          placeholder="Search customers"
          :debounce="250"
          @ion-input="onSearchInput"
        />
      </ion-toolbar>
    </ion-header>
    <ion-content>
      <Transition name="view-fade" mode="out-in">
        <div v-if="loading" key="loading" class="skel-list">
          <div v-for="n in 6" :key="n" class="skel-row">
            <div class="skel-bone" />
            <div class="skel-bone" />
          </div>
        </div>
        <div v-else-if="error" key="error" class="state-block state-block--error">
          <p>{{ error }}</p>
          <ion-button size="small" fill="outline" @click="fetchCustomers">Retry</ion-button>
        </div>
        <div v-else-if="!customers.length" key="empty" class="state-block">
          <p>No customers found.</p>
        </div>
        <div v-else key="results" class="items-results">
          <ion-list lines="full">
            <ion-item v-for="c in customers" :key="c.id" button @click="pick(c)">
              <ion-label>
                <h2>{{ c.displayName }}</h2>
                <p>#{{ c.number }}{{ c.city ? ` · ${c.city}` : '' }}</p>
              </ion-label>
            </ion-item>
          </ion-list>
          <div class="pager">
            <ion-button fill="clear" size="small" :disabled="offset === 0" @click="goPrevPage">
              <ion-icon :icon="chevronBackOutline" slot="start" /> Prev
            </ion-button>
            <span class="pager-label">{{ pagerLabel }}</span>
            <ion-button fill="clear" size="small" :disabled="!hasNextPage" @click="goNextPage">
              Next <ion-icon :icon="chevronForwardOutline" slot="end" />
            </ion-button>
          </div>
        </div>
      </Transition>
    </ion-content>
  </ion-page>
</template>

<script setup lang="ts">
import { ref, computed } from 'vue';
import {
  IonPage, IonHeader, IonToolbar, IonTitle, IonButtons, IonButton, IonIcon, IonSearchbar,
  IonContent, IonList, IonItem, IonLabel, modalController,
} from '@ionic/vue';
import { closeOutline, chevronBackOutline, chevronForwardOutline } from 'ionicons/icons';
import { ApiService } from '@/services/api.service';
import { CustomerCatalogService } from '@/services/customer-catalog.service';
import { useAuthStore } from '@/stores/auth.store';
import type { Customer, Page } from '@/types';

const authStore = useAuthStore();
const PAGE_SIZE = 25;
// Only customers tied to this BC Location Code are selectable here — business request.
const ALLOWED_LOCATION_CODE = 'SB03';

// Data goes back to the caller via modalController.dismiss(data, role) — see
// the equivalent comment in ItemSelectorModal.vue for why emit() cannot work
// here (Ionic Vue's modalController never wires this component's emits to
// anything the caller can listen for).

const searchTerm = ref('');
const customers = ref<Customer[]>([]);
const loading = ref(false);
const error = ref<string | null>(null);
const offset = ref(0);
const total = ref(0);

const hasNextPage = computed(() => offset.value + PAGE_SIZE < total.value);
const pagerLabel = computed(() => {
  if (!total.value) return '0 customers';
  const from = offset.value + 1;
  const to = Math.min(offset.value + customers.value.length, total.value);
  return `${from}–${to} of ${total.value}`;
});

// Filters/paginates the cached (already chain=true) customer catalog
// client-side — matches against the full dataset, not a per-field window
// capped server-side, which is what caused short/common searches to miss
// customers until the term narrowed enough to fit that window.
function filterCatalog(catalog: Customer[], search: string, limit: number, off: number): Page<Customer> {
  const term = search.trim().toLowerCase();
  const byLocation = catalog.filter((c) => c.locationCode === ALLOWED_LOCATION_CODE);
  const filtered = term
    ? byLocation.filter((c) => c.displayName.toLowerCase().includes(term) || c.number.toLowerCase().includes(term))
    : byLocation;
  return { value: filtered.slice(off, off + limit), total: filtered.length, limit, offset: off };
}

let token = 0;
async function fetchCustomers(): Promise<void> {
  loading.value = true;
  error.value = null;
  const t = ++token;
  try {
    const cached = CustomerCatalogService.getCustomers(authStore.company?.code ?? '');
    let page: Page<Customer>;
    if (cached) {
      page = filterCatalog(cached, searchTerm.value, PAGE_SIZE, offset.value);
    } else {
      // shortcut: the catalog cache isn't warm yet (narrow window right after
      // login) — this live page is server-paginated/searched before the
      // locationCode filter below runs, so `total`/the pager label can read a
      // little high here. Upgrade to a backend locationCode param if this
      // fallback path turns out to be hit often in practice.
      const raw = await ApiService.getCustomers({ search: searchTerm.value.trim(), limit: PAGE_SIZE, offset: offset.value });
      page = { ...raw, value: raw.value.filter((c) => c.locationCode === ALLOWED_LOCATION_CODE) };
    }
    if (t !== token) return;
    customers.value = page.value;
    total.value = page.total;
  } catch (err) {
    if (t !== token) return;
    error.value = err instanceof Error ? err.message : 'Could not load customers.';
  } finally {
    if (t === token) loading.value = false;
  }
}

function onSearchInput(): void {
  offset.value = 0;
  fetchCustomers();
}

function goNextPage(): void {
  offset.value += PAGE_SIZE;
  fetchCustomers();
}

function goPrevPage(): void {
  offset.value = Math.max(0, offset.value - PAGE_SIZE);
  fetchCustomers();
}

fetchCustomers();

function pick(c: Customer): void {
  modalController.dismiss(c, 'picked');
}
</script>

<style scoped>
.pager {
  display: flex;
  align-items: center;
  justify-content: space-between;
  padding: 8px 16px 20px;
}

.pager-label {
  color: var(--app-text-muted);
  font-size: var(--text-sm);
}

.state-block {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 8px;
  padding: 48px 24px;
  color: var(--app-text-muted);
  text-align: center;
}

.state-block--error { color: var(--ion-color-danger); }
</style>
