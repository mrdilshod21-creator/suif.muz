import { Router } from 'express';
import { z } from 'zod';
import { requireAuth } from '../auth';
import { dbError, ensureProfile, ensureTrack } from '../repo';
import { admin, userClient } from '../supabase';

export const meRouter = Router();

/** GET /api/me — profil (yo'q bo'lsa yaratiladi). */
meRouter.get('/me', requireAuth, async (req, res) => {
  const user = req.user!;
  await ensureProfile(user);

  const db = userClient(user.token);
  const { data, error } = await db.from('profiles').select('*').eq('id', user.id).single();
  if (error) throw dbError(error);

  // Mehmon hisobga aylangan bo'lsa, is_guest bayrog'ini sinxronlash.
  if (data.is_guest && !user.isAnonymous) {
    await admin.from('profiles').update({ is_guest: false }).eq('id', user.id);
    data.is_guest = false;
  }
  res.json(data);
});

const patchSchema = z
  .object({
    username: z.string().trim().min(1).max(40),
    isPublic: z.boolean(),
    bgTemplateId: z.string().uuid().nullable(),
  })
  .partial()
  .strict();

/** PATCH /api/me  { username?, isPublic?, bgTemplateId? } */
meRouter.patch('/me', requireAuth, async (req, res) => {
  const body = patchSchema.parse(req.body);
  const user = req.user!;
  if (Object.keys(body).length === 0) {
    return res.status(400).json({ error: { code: 'VALIDATION', message: "O'zgartirish uchun maydon yo'q" } });
  }
  await ensureProfile(user);

  const patch: Record<string, unknown> = { updated_at: new Date().toISOString() };
  if (body.username !== undefined) patch.username = body.username;
  if (body.isPublic !== undefined) patch.is_public = body.isPublic;
  if (body.bgTemplateId !== undefined) patch.bg_template_id = body.bgTemplateId;

  const { data, error } = await userClient(user.token)
    .from('profiles')
    .update(patch)
    .eq('id', user.id)
    .select('*')
    .single();
  if (error) throw dbError(error);
  res.json(data);
});

/** POST /api/history  { youtubeId, listenedSec >= 30 } — TOP chartlar shundan hisoblanadi. */
meRouter.post('/history', requireAuth, async (req, res) => {
  const body = z
    .object({
      youtubeId: z.string().regex(/^[\w-]{11}$/),
      listenedSec: z.number().int().min(30).max(86400),
    })
    .parse(req.body);
  const user = req.user!;

  await ensureProfile(user);
  const track = await ensureTrack(body.youtubeId);

  // Haqiqiy davomiylikdan oshib ketgan qiymatni qirqamiz (soxta statistika).
  const listened =
    track.duration_sec > 0 ? Math.min(body.listenedSec, track.duration_sec) : body.listenedSec;
  if (listened < 30) {
    return res.status(400).json({ error: { code: 'TOO_SHORT', message: 'Kamida 30 soniya eshitilishi kerak' } });
  }

  const { error } = await userClient(user.token)
    .from('play_history')
    .insert({ user_id: user.id, youtube_id: body.youtubeId, listened_sec: listened });
  if (error) throw dbError(error);
  res.status(201).json({ ok: true, listened_sec: listened });
});

/** GET /api/me/history?limit=50 — oxirgi tinglanganlar. */
meRouter.get('/me/history', requireAuth, async (req, res) => {
  const { limit } = z
    .object({ limit: z.coerce.number().int().min(1).max(100).default(50) })
    .parse(req.query);
  const user = req.user!;

  const { data, error } = await userClient(user.token)
    .from('play_history')
    .select('id, listened_sec, played_at, tracks(youtube_id, title, artist, duration_sec, thumb_url)')
    .eq('user_id', user.id)
    .order('played_at', { ascending: false })
    .limit(limit);
  if (error) throw dbError(error);
  res.json({ items: data });
});
