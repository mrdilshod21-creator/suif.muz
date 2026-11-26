import { TtlCache } from './cache';
import { config } from './config';
import { HttpError } from './errors';
import type { Track } from './types';

const BASE = 'https://www.googleapis.com/youtube/v3';

async function ytFetch<T>(
  path: string,
  params: Record<string, string | number | undefined>,
): Promise<T> {
  const url = new URL(BASE + path);
  for (const [k, v] of Object.entries(params)) {
    if (v !== undefined && v !== '') url.searchParams.set(k, String(v));
  }
  url.searchParams.set('key', config.youtubeApiKey);

  let res: Response;
  try {
    res = await fetch(url, { signal: AbortSignal.timeout(10_000) });
  } catch {
    throw new HttpError(504, 'YouTube API javob bermadi', 'YOUTUBE_TIMEOUT');
  }

  if (!res.ok) {
    // Xatoga URL (kalit) qo'shilmaydi.
    const body = (await res.json().catch(() => null)) as {
      error?: { errors?: { reason?: string }[] };
    } | null;
    const reason = body?.error?.errors?.[0]?.reason;
    if (
      res.status === 403 &&
      (reason === 'quotaExceeded' || reason === 'dailyLimitExceeded' || reason === 'rateLimitExceeded')
    ) {
      throw new HttpError(429, 'YouTube API kunlik limiti tugagan', 'YOUTUBE_QUOTA');
    }
    if (res.status === 400 || res.status === 403) {
      throw new HttpError(502, `YouTube API so'rovni rad etdi (${reason ?? res.status})`, 'YOUTUBE_REJECTED');
    }
    throw new HttpError(502, `YouTube API xatosi (${res.status})`, 'YOUTUBE_ERROR');
  }
  return (await res.json()) as T;
}

interface Thumb {
  url?: string;
}
interface VideoItem {
  id: string;
  snippet?: {
    title?: string;
    channelTitle?: string;
    thumbnails?: Record<string, Thumb | undefined>;
  };
  contentDetails?: { duration?: string };
}

/** ISO 8601 (PT1H2M3S) -> soniya. Jonli efir (P0D) -> 0. */
export function parseIsoDuration(iso: string | undefined): number {
  if (!iso) return 0;
  const m = /^P(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?)?$/.exec(iso);
  if (!m) return 0;
  const [, d, h, min, s] = m.map((x) => (x ? Number(x) : 0));
  return d * 86400 + h * 3600 + min * 60 + s;
}

function mapVideo(item: VideoItem): Track {
  const sn = item.snippet ?? {};
  const t = sn.thumbnails ?? {};
  return {
    youtube_id: item.id,
    title: sn.title ?? 'Nomsiz',
    artist: (sn.channelTitle ?? "Noma'lum ijrochi").replace(/\s*-\s*Topic$/i, ''),
    duration_sec: parseIsoDuration(item.contentDetails?.duration),
    thumb_url:
      t.maxres?.url ?? t.high?.url ?? t.medium?.url ?? t.default?.url ??
      `https://i.ytimg.com/vi/${item.id}/hqdefault.jpg`,
    avg_rating: 0,
    rating_count: 0,
    has_subtitle: false,
  };
}

const videoCache = new TtlCache<Track>(60 * 60_000, 2000);
const searchCache = new TtlCache<{ items: Track[]; nextPageToken: string | null }>(10 * 60_000, 300);

/** videos.list (1 kvota birligi / 50 ta video). Tartibni saqlaydi. */
export async function getVideos(ids: string[]): Promise<Track[]> {
  const unique = [...new Set(ids)];
  const found = new Map<string, Track>();
  const missing: string[] = [];
  for (const id of unique) {
    const hit = videoCache.get(id);
    if (hit) found.set(id, hit);
    else missing.push(id);
  }

  for (let i = 0; i < missing.length; i += 50) {
    const chunk = missing.slice(i, i + 50);
    const data = await ytFetch<{ items?: VideoItem[] }>('/videos', {
      part: 'snippet,contentDetails',
      id: chunk.join(','),
      maxResults: 50,
    });
    for (const item of data.items ?? []) {
      const track = mapVideo(item);
      videoCache.set(track.youtube_id, track);
      found.set(track.youtube_id, track);
    }
  }
  return unique.map((id) => found.get(id)).filter((t): t is Track => t !== undefined);
}

export type SearchFilter = 'all' | 'songs' | 'clips' | 'albums';

/** search.list (100 kvota birligi!) — shuning uchun 10 daqiqalik kesh bor. */
export async function searchTracks(q: string, filter: SearchFilter, pageToken?: string) {
  const cacheKey = `${filter}|${pageToken ?? ''}|${q.toLowerCase()}`;
  const cached = searchCache.get(cacheKey);
  if (cached) return cached;

  const query =
    filter === 'albums' ? `${q} full album` : filter === 'clips' ? `${q} official music video` : q;

  const data = await ytFetch<{ items?: { id?: { videoId?: string } }[]; nextPageToken?: string }>(
    '/search',
    {
      part: 'id',
      type: 'video',
      q: query,
      maxResults: 20,
      videoCategoryId: filter === 'songs' ? '10' : undefined,
      safeSearch: 'none',
      pageToken,
    },
  );

  const ids = (data.items ?? []).map((i) => i.id?.videoId).filter((id): id is string => !!id);
  const items = ids.length ? await getVideos(ids) : [];
  const result = { items, nextPageToken: data.nextPageToken ?? null };
  searchCache.set(cacheKey, result);
  return result;
}

/** youtube.com/watch?v=, youtu.be/, /shorts/, /embed/, music.youtube.com havolalaridan ID ajratadi. */
export function extractVideoId(input: string): string | null {
  let url: URL;
  try {
    url = new URL(input.trim());
  } catch {
    return null;
  }
  const host = url.hostname.replace(/^www\.|^m\.|^music\./, '');
  let id: string | null = null;
  if (host === 'youtu.be') id = url.pathname.slice(1).split('/')[0];
  else if (host === 'youtube.com') {
    if (url.pathname === '/watch') id = url.searchParams.get('v');
    else {
      const m = /^\/(?:shorts|embed|live|v)\/([\w-]{11})/.exec(url.pathname);
      id = m?.[1] ?? null;
    }
  }
  return id && /^[\w-]{11}$/.test(id) ? id : null;
}
