import { Router } from 'express';
import { z } from 'zod';
import { requireAuth } from '../auth';
import { dbError, ensureProfile, ensureTrack, trackStats } from '../repo';
import { admin, userClient } from '../supabase';

export const tracksRouter = Router();

const idSchema = z.string().regex(/^[\w-]{11}$/, "Noto'g'ri YouTube ID");
const langSchema = z.string().regex(/^[a-z]{2,3}(-[A-Za-z]{2,4})?$/).default('uz');

/** GET /api/tracks/:youtubeId — trek ma'lumoti (bazada bo'lmasa YouTube'dan olib saqlanadi). */
tracksRouter.get('/tracks/:youtubeId', async (req, res) => {
  const id = idSchema.parse(req.params.youtubeId);
  res.json(await ensureTrack(id));
});

/** GET /api/tracks/:youtubeId/rating — mening bahom. */
tracksRouter.get('/tracks/:youtubeId/rating', requireAuth, async (req, res) => {
  const id = idSchema.parse(req.params.youtubeId);
  const user = req.user!;
  const { data, error } = await userClient(user.token)
    .from('track_ratings')
    .select('stars')
    .eq('youtube_id', id)
    .eq('user_id', user.id)
    .maybeSingle();
  if (error) throw dbError(error);
  res.json({ stars: data?.stars ?? null });
});

/** PUT /api/tracks/:youtubeId/rating  { stars: 1..5 } */
tracksRouter.put('/tracks/:youtubeId/rating', requireAuth, async (req, res) => {
  const id = idSchema.parse(req.params.youtubeId);
  const { stars } = z.object({ stars: z.number().int().min(1).max(5) }).parse(req.body);
  const user = req.user!;

  await ensureProfile(user);
  await ensureTrack(id);

  const { error } = await userClient(user.token)
    .from('track_ratings')
    .upsert(
      { user_id: user.id, youtube_id: id, stars, updated_at: new Date().toISOString() },
      { onConflict: 'user_id,youtube_id' },
    );
  if (error) throw dbError(error);

  res.json({ stars, ...(await trackStats(id)) });
});

/** DELETE /api/tracks/:youtubeId/rating */
tracksRouter.delete('/tracks/:youtubeId/rating', requireAuth, async (req, res) => {
  const id = idSchema.parse(req.params.youtubeId);
  const user = req.user!;
  const { error } = await userClient(user.token)
    .from('track_ratings')
    .delete()
    .eq('youtube_id', id)
    .eq('user_id', user.id);
  if (error) throw dbError(error);
  res.json({ stars: null, ...(await trackStats(id)) });
});

/** GET /api/tracks/:youtubeId/subtitles?lang=uz — keshlangan vaqt kodli subtitrlar. */
tracksRouter.get('/tracks/:youtubeId/subtitles', async (req, res) => {
  const id = idSchema.parse(req.params.youtubeId);
  const lang = langSchema.parse(req.query.lang);
  const { data, error } = await admin
    .from('subtitles')
    .select('lang, segments')
    .eq('youtube_id', id)
    .eq('lang', lang)
    .maybeSingle();
  if (error) throw dbError(error);
  res.json({ lang, segments: data?.segments ?? [], cached: Boolean(data) });
});

const segmentSchema = z
  .object({
    start: z.number().min(0).max(86400),
    end: z.number().min(0).max(86400),
    text: z.string().trim().min(1).max(500),
  })
  .refine((s) => s.end >= s.start, 'end start dan kichik bo‘lmasligi kerak');

/**
 * PUT /api/tracks/:youtubeId/subtitles  { lang, segments: [{start,end,text}] }
 * YouTube'ning tayyor subtitrini klient yuklab, umumiy keshga qo'shadi.
 * Birinchi yozgan yutadi: mavjud subtitr ustidan yozilmaydi.
 */
tracksRouter.put('/tracks/:youtubeId/subtitles', requireAuth, async (req, res) => {
  const id = idSchema.parse(req.params.youtubeId);
  const body = z
    .object({ lang: langSchema, segments: z.array(segmentSchema).min(1).max(3000) })
    .parse(req.body);

  await ensureTrack(id);
  const { error } = await admin.from('subtitles').upsert(
    { youtube_id: id, lang: body.lang, segments: body.segments },
    { onConflict: 'youtube_id,lang', ignoreDuplicates: true },
  );
  if (error) throw dbError(error);
  res.status(201).json({ ok: true, lang: body.lang, count: body.segments.length });
});
