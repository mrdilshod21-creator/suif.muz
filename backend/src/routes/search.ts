import { Router } from 'express';
import rateLimit from 'express-rate-limit';
import { z } from 'zod';
import { overlayStats } from '../repo';
import { extractVideoId, getVideos, searchTracks } from '../youtube';

export const searchRouter = Router();

// search.list kvotasi qimmat (100 birlik/so'rov), shuning uchun qat'iyroq limit.
const searchLimiter = rateLimit({
  windowMs: 60_000,
  limit: 30,
  standardHeaders: 'draft-7',
  legacyHeaders: false,
  message: { error: { code: 'RATE_LIMITED', message: "Juda ko'p qidiruv. Biroz kuting" } },
});

const querySchema = z.object({
  q: z.string().trim().min(1).max(200),
  filter: z.enum(['all', 'songs', 'clips', 'albums']).default('all'),
  pageToken: z.string().max(100).optional(),
});

/** GET /api/search?q=...&filter=all|songs|clips|albums&pageToken=...  (q YouTube havolasi ham bo'lishi mumkin) */
searchRouter.get('/search', searchLimiter, async (req, res) => {
  const { q, filter, pageToken } = querySchema.parse(req.query);

  const videoId = extractVideoId(q);
  if (videoId) {
    const items = await overlayStats(await getVideos([videoId]));
    return res.json({ items, nextPageToken: null });
  }

  const result = await searchTracks(q, filter, pageToken);
  res.json({ items: await overlayStats(result.items), nextPageToken: result.nextPageToken });
});
