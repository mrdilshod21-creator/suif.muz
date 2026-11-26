import { Router } from 'express';
import { TtlCache } from '../cache';
import { dbError } from '../repo';
import { publicClient } from '../supabase';

export const chartsRouter = Router();

const cache = new TtlCache<unknown>(60_000, 20);

async function cached(key: string, load: () => Promise<unknown>) {
  const hit = cache.get(key);
  if (hit !== undefined) return hit;
  const value = await load();
  cache.set(key, value);
  return value;
}

async function readView(view: string, limit: number) {
  const { data, error } = await publicClient.from(view).select('*').limit(limit);
  if (error) throw dbError(error);
  return data ?? [];
}

/** GET /api/charts/weekly — Hafta TOP-50 (rank_delta bilan). */
chartsRouter.get('/charts/weekly', async (_req, res) => {
  res.json({ items: await cached('weekly', () => readView('weekly_top_tracks', 50)) });
});

/** GET /api/charts/monthly — Oylik TOP-50. */
chartsRouter.get('/charts/monthly', async (_req, res) => {
  res.json({ items: await cached('monthly', () => readView('monthly_top_tracks', 50)) });
});

/** GET /api/listeners — faol tinglovchilar (faqat is_public = true). */
chartsRouter.get('/listeners', async (_req, res) => {
  res.json({ items: await cached('listeners', () => readView('public_active_listeners', 20)) });
});

/** GET /api/backgrounds — rasmiy fon shablonlari. */
chartsRouter.get('/backgrounds', async (_req, res) => {
  const items = await cached('backgrounds', async () => {
    const { data, error } = await publicClient.from('backgrounds').select('*').eq('is_active', true);
    if (error) throw dbError(error);
    return data ?? [];
  });
  res.json({ items });
});
