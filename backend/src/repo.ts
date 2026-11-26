import { TtlCache } from './cache';
import { HttpError } from './errors';
import { admin } from './supabase';
import type { AuthUser, Track } from './types';
import { getVideos } from './youtube';

interface PgError {
  code?: string;
  message?: string;
}

/** Supabase/PostgREST xatolarini mijozga mos HTTP xatosiga aylantiradi. */
export function dbError(e: PgError): HttpError {
  if (e.code === '42P01' || e.code === 'PGRST205' || e.code === 'PGRST200') {
    return new HttpError(
      503,
      "Baza sxemasi topilmadi. backend/supabase/migrations ichidagi SQL'ni Supabase'da bajaring",
      'SCHEMA_MISSING',
    );
  }
  if (e.code === 'PGRST301' || e.code === 'PGRST303') {
    return new HttpError(401, 'Token yaroqsiz', 'UNAUTHORIZED');
  }
  if (e.code === '42501') return new HttpError(403, "Ruxsat yo'q", 'FORBIDDEN');
  console.error('[db]', e.code, e.message);
  return new HttpError(500, "Ma'lumotlar bazasi xatosi", 'DB_ERROR');
}

/** Qidiruv natijalariga bazadagi reyting/subtitr holatini qo'shadi (xato bo'lsa e'tiborsiz). */
export async function overlayStats(tracks: Track[]): Promise<Track[]> {
  if (!tracks.length) return tracks;
  const { data } = await admin
    .from('tracks')
    .select('youtube_id, avg_rating, rating_count, has_subtitle')
    .in('youtube_id', tracks.map((t) => t.youtube_id));
  if (!data?.length) return tracks;
  const stats = new Map(data.map((r) => [r.youtube_id as string, r]));
  return tracks.map((t) => {
    const s = stats.get(t.youtube_id);
    return s
      ? {
          ...t,
          avg_rating: Number(s.avg_rating),
          rating_count: Number(s.rating_count),
          has_subtitle: Boolean(s.has_subtitle),
        }
      : t;
  });
}

/**
 * Trek bazada bo'lsa o'shani qaytaradi; yo'q bo'lsa YouTube API'dan olib saqlaydi.
 * Metadata klientdan emas, faqat YouTube'dan olinadi (soxtalashtirishning oldini oladi).
 */
export async function ensureTrack(youtubeId: string): Promise<Track> {
  const { data, error } = await admin
    .from('tracks')
    .select('youtube_id, title, artist, duration_sec, thumb_url, avg_rating, rating_count, has_subtitle')
    .eq('youtube_id', youtubeId)
    .maybeSingle();
  if (error) throw dbError(error);
  if (data) {
    return {
      ...data,
      avg_rating: Number(data.avg_rating),
      rating_count: Number(data.rating_count),
    } as Track;
  }

  const [track] = await getVideos([youtubeId]);
  if (!track) throw new HttpError(404, 'Video topilmadi', 'NOT_FOUND');

  const { error: insertError } = await admin.from('tracks').upsert(
    {
      youtube_id: track.youtube_id,
      title: track.title,
      artist: track.artist,
      duration_sec: track.duration_sec,
      thumb_url: track.thumb_url,
    },
    { onConflict: 'youtube_id', ignoreDuplicates: true },
  );
  if (insertError) throw dbError(insertError);
  return track;
}

export async function trackStats(youtubeId: string) {
  const { data, error } = await admin
    .from('tracks')
    .select('avg_rating, rating_count')
    .eq('youtube_id', youtubeId)
    .single();
  if (error) throw dbError(error);
  return { avg_rating: Number(data.avg_rating), rating_count: Number(data.rating_count) };
}

const knownProfiles = new TtlCache<true>(10 * 60_000, 5000);

/** profiles qatori (FK uchun) mavjudligini ta'minlaydi. Odatda auth trigger yaratadi. */
export async function ensureProfile(user: AuthUser): Promise<void> {
  if (knownProfiles.get(user.id)) return;
  const { error } = await admin.from('profiles').upsert(
    {
      id: user.id,
      username: user.isAnonymous ? 'Mehmon' : (user.email?.split('@')[0] ?? 'Foydalanuvchi'),
      is_guest: user.isAnonymous,
    },
    { onConflict: 'id', ignoreDuplicates: true },
  );
  if (error) throw dbError(error);
  knownProfiles.set(user.id, true);
}
