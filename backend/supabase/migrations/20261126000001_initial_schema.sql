-- suiz.myz — Supabase PostgreSQL Sxemasi, RLS Maxfiylik Qoidalari, Triggerlar va TOP View'lar
-- V1.0

-- 1. BACKGROUNDS (Rasmiy Template fonlar katalogi)
CREATE TABLE IF NOT EXISTS public.backgrounds (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    title TEXT NOT NULL,
    category TEXT NOT NULL DEFAULT 'emerald',
    media_type TEXT NOT NULL CHECK (media_type IN ('image', 'video', 'gradient')),
    file_url TEXT NOT NULL,
    colors_json JSONB DEFAULT '["#0C1110", "#15221E", "#223831"]'::jsonb,
    is_active BOOLEAN NOT NULL DEFAULT true,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 2. PROFILES (Foydalanuvchilar va Mehmon rejimi)
CREATE TABLE IF NOT EXISTS public.profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    username TEXT NOT NULL DEFAULT 'Mehmon',
    avatar_url TEXT,
    is_guest BOOLEAN NOT NULL DEFAULT true,
    is_public BOOLEAN NOT NULL DEFAULT true,
    bg_template_id UUID REFERENCES public.backgrounds(id) ON DELETE SET NULL,
    custom_bg_local TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 3. TRACKS (YouTube'dan olingan treklar kesh-katalogi)
CREATE TABLE IF NOT EXISTS public.tracks (
    youtube_id TEXT PRIMARY KEY,
    title TEXT NOT NULL,
    artist TEXT NOT NULL,
    duration_sec INTEGER NOT NULL DEFAULT 0,
    thumb_url TEXT,
    avg_rating NUMERIC(3, 2) NOT NULL DEFAULT 0.00,
    rating_count INTEGER NOT NULL DEFAULT 0,
    has_subtitle BOOLEAN NOT NULL DEFAULT false,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 4. SUBTITLES (Vaqt kodli subtitrlar keshi)
CREATE TABLE IF NOT EXISTS public.subtitles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    youtube_id TEXT NOT NULL REFERENCES public.tracks(youtube_id) ON DELETE CASCADE,
    lang TEXT NOT NULL DEFAULT 'uz',
    segments JSONB NOT NULL DEFAULT '[]'::jsonb,
    srt_storage_url TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (youtube_id, lang)
);

-- 5. PLAY_HISTORY (Kamida 30 soniya eshitilgan tinglov yozuvlari)
CREATE TABLE IF NOT EXISTS public.play_history (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    youtube_id TEXT NOT NULL REFERENCES public.tracks(youtube_id) ON DELETE CASCADE,
    listened_sec INTEGER NOT NULL CHECK (listened_sec >= 30),
    played_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_play_history_played_at ON public.play_history (played_at DESC);
CREATE INDEX IF NOT EXISTS idx_play_history_youtube_id ON public.play_history (youtube_id);
CREATE INDEX IF NOT EXISTS idx_play_history_user_id ON public.play_history (user_id);

-- 6. TRACK_RATINGS (1 dan 5 gacha yulduzli baholar)
CREATE TABLE IF NOT EXISTS public.track_ratings (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    youtube_id TEXT NOT NULL REFERENCES public.tracks(youtube_id) ON DELETE CASCADE,
    stars INTEGER NOT NULL CHECK (stars BETWEEN 1 AND 5),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (user_id, youtube_id)
);

-- ============================================================================
-- TRIGGERLAR
-- ============================================================================

-- A) Reyting o'zgarganda tracks.avg_rating va rating_count ni avtomatik yangilash
CREATE OR REPLACE FUNCTION public.update_track_rating_stats()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    target_track_id TEXT;
BEGIN
    target_track_id := COALESCE(NEW.youtube_id, OLD.youtube_id);

    UPDATE public.tracks
    SET
        avg_rating = COALESCE((
            SELECT ROUND(AVG(stars)::numeric, 2)
            FROM public.track_ratings
            WHERE youtube_id = target_track_id
        ), 0.00),
        rating_count = (
            SELECT COUNT(*)
            FROM public.track_ratings
            WHERE youtube_id = target_track_id
        )
    WHERE youtube_id = target_track_id;

    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS trg_track_ratings_stats ON public.track_ratings;
CREATE TRIGGER trg_track_ratings_stats
AFTER INSERT OR UPDATE OR DELETE ON public.track_ratings
FOR EACH ROW EXECUTE FUNCTION public.update_track_rating_stats();

-- B) Subtitr qo'shilganda tracks.has_subtitle = true qilish
CREATE OR REPLACE FUNCTION public.mark_track_has_subtitle()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
    UPDATE public.tracks
    SET has_subtitle = true
    WHERE youtube_id = NEW.youtube_id;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_subtitles_mark_track ON public.subtitles;
CREATE TRIGGER trg_subtitles_mark_track
AFTER INSERT OR UPDATE ON public.subtitles
FOR EACH ROW EXECUTE FUNCTION public.mark_track_has_subtitle();

-- C) Yangi auth.users yaratilganda avtomatik profiles yozuvi ochish
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    INSERT INTO public.profiles (id, username, is_guest, is_public)
    VALUES (
        NEW.id,
        COALESCE(NEW.raw_user_meta_data->>'full_name', NEW.raw_user_meta_data->>'name', 'Foydalanuvchi'),
        COALESCE((NEW.is_anonymous), true),
        true
    )
    ON CONFLICT (id) DO NOTHING;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
AFTER INSERT ON auth.users
FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- ============================================================================
-- ROW LEVEL SECURITY (RLS) MAXFIYLIK QOIDALARI
-- ============================================================================

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tracks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.subtitles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.play_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.track_ratings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.backgrounds ENABLE ROW LEVEL SECURITY;

-- Profiles: is_public = false bo'lsa boshqalardan yashiriladi
CREATE POLICY "Public profiles are viewable by everyone, private only by owner"
    ON public.profiles FOR SELECT
    USING (is_public = true OR auth.uid() = id);

CREATE POLICY "Users can insert their own profile"
    ON public.profiles FOR INSERT
    WITH CHECK (auth.uid() = id);

CREATE POLICY "Users can update their own profile"
    ON public.profiles FOR UPDATE
    USING (auth.uid() = id)
    WITH CHECK (auth.uid() = id);

-- Tracks: hamma ko'ra oladi, tizimga kirganlar (mehmon ham) qo'sha oladi
CREATE POLICY "Tracks are viewable by everyone"
    ON public.tracks FOR SELECT
    USING (true);

CREATE POLICY "Authenticated users can insert tracks"
    ON public.tracks FOR INSERT
    TO authenticated
    WITH CHECK (true);

CREATE POLICY "Authenticated users can update tracks"
    ON public.tracks FOR UPDATE
    TO authenticated
    USING (true);

-- Subtitles: hamma ko'ra oladi
CREATE POLICY "Subtitles are viewable by everyone"
    ON public.subtitles FOR SELECT
    USING (true);

CREATE POLICY "Authenticated users can insert subtitles"
    ON public.subtitles FOR INSERT
    TO authenticated
    WITH CHECK (true);

-- Play History: faqat egasi ko'radi va yozadi (TOP view'lar SECURITY INVOKER/DEFINER orqali)
CREATE POLICY "Users can view their own play history"
    ON public.play_history FOR SELECT
    USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own play history"
    ON public.play_history FOR INSERT
    WITH CHECK (auth.uid() = user_id);

-- Track Ratings: hamma ko'ra oladi, foydalanuvchi o'z bahosini boshqaradi
CREATE POLICY "Track ratings are viewable by everyone"
    ON public.track_ratings FOR SELECT
    USING (true);

CREATE POLICY "Users can insert their own rating"
    ON public.track_ratings FOR INSERT
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own rating"
    ON public.track_ratings FOR UPDATE
    USING (auth.uid() = user_id);

CREATE POLICY "Users can delete their own rating"
    ON public.track_ratings FOR DELETE
    USING (auth.uid() = user_id);

-- Backgrounds: faqat aktiv fonlar ko'rinadi
CREATE POLICY "Active backgrounds are viewable by everyone"
    ON public.backgrounds FOR SELECT
    USING (is_active = true);

-- ============================================================================
-- ANALITIK VIEW'LAR (HAFTA TOP-50 VA OYLIK TOP-50)
-- ============================================================================

CREATE OR REPLACE VIEW public.weekly_top_tracks
WITH (security_invoker = false)
AS
WITH current_week AS (
    SELECT
        ph.youtube_id,
        COUNT(*) AS plays_count,
        ROUND(SUM(ph.listened_sec) / 60.0, 1) AS total_minutes,
        ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC, SUM(ph.listened_sec) DESC) AS current_rank
    FROM public.play_history ph
    WHERE ph.played_at >= now() - INTERVAL '7 days'
    GROUP BY ph.youtube_id
),
previous_week AS (
    SELECT
        ph.youtube_id,
        ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC, SUM(ph.listened_sec) DESC) AS prev_rank
    FROM public.play_history ph
    WHERE ph.played_at >= now() - INTERVAL '14 days'
      AND ph.played_at < now() - INTERVAL '7 days'
    GROUP BY ph.youtube_id
)
SELECT
    t.youtube_id,
    t.title,
    t.artist,
    t.duration_sec,
    t.thumb_url,
    cw.plays_count,
    cw.total_minutes,
    t.avg_rating,
    t.has_subtitle,
    COALESCE(pw.prev_rank - cw.current_rank, 0)::INTEGER AS rank_delta
FROM current_week cw
JOIN public.tracks t ON t.youtube_id = cw.youtube_id
LEFT JOIN previous_week pw ON pw.youtube_id = cw.youtube_id
ORDER BY cw.plays_count DESC, t.avg_rating DESC
LIMIT 50;

CREATE OR REPLACE VIEW public.monthly_top_tracks
WITH (security_invoker = false)
AS
WITH current_month AS (
    SELECT
        ph.youtube_id,
        COUNT(*) AS plays_count,
        ROUND(SUM(ph.listened_sec) / 60.0, 1) AS total_minutes,
        ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC, SUM(ph.listened_sec) DESC) AS current_rank
    FROM public.play_history ph
    WHERE ph.played_at >= now() - INTERVAL '30 days'
    GROUP BY ph.youtube_id
),
previous_month AS (
    SELECT
        ph.youtube_id,
        ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC, SUM(ph.listened_sec) DESC) AS prev_rank
    FROM public.play_history ph
    WHERE ph.played_at >= now() - INTERVAL '60 days'
      AND ph.played_at < now() - INTERVAL '30 days'
    GROUP BY ph.youtube_id
)
SELECT
    t.youtube_id,
    t.title,
    t.artist,
    t.duration_sec,
    t.thumb_url,
    cm.plays_count,
    cm.total_minutes,
    t.avg_rating,
    t.has_subtitle,
    COALESCE(pm.prev_rank - cm.current_rank, 0)::INTEGER AS rank_delta
FROM current_month cm
JOIN public.tracks t ON t.youtube_id = cm.youtube_id
LEFT JOIN previous_month pm ON pm.youtube_id = cm.youtube_id
ORDER BY cm.plays_count DESC, t.avg_rating DESC
LIMIT 50;

-- Faol tinglovchilar (faqat is_public = true profillar)
CREATE OR REPLACE VIEW public.public_active_listeners
WITH (security_invoker = false)
AS
SELECT
    p.id,
    p.username,
    p.avatar_url,
    COUNT(ph.id) AS total_plays,
    ROUND(COALESCE(SUM(ph.listened_sec), 0) / 60.0, 0)::INTEGER AS total_minutes
FROM public.profiles p
LEFT JOIN public.play_history ph
    ON ph.user_id = p.id
   AND ph.played_at >= now() - INTERVAL '7 days'
WHERE p.is_public = true
GROUP BY p.id, p.username, p.avatar_url
ORDER BY total_plays DESC, total_minutes DESC
LIMIT 20;

-- ============================================================================
-- STORAGE BUCKETS
-- ============================================================================
INSERT INTO storage.buckets (id, name, public)
VALUES
    ('templates', 'templates', true),
    ('avatars', 'avatars', true),
    ('subtitles', 'subtitles', true)
ON CONFLICT (id) DO NOTHING;

-- ============================================================================
-- BOSHLANG'ICH TEMPLATE FONLAR (SEED)
-- ============================================================================
INSERT INTO public.backgrounds (title, category, media_type, file_url, colors_json)
VALUES
    ('Zumrad Kecha', 'emerald', 'gradient', '', '["#0C1110", "#15221E", "#223831"]'::jsonb),
    ('Yalpiz Neon', 'neon', 'gradient', '', '["#0A1914", "#123529", "#A6F4C5"]'::jsonb),
    ('Okean Chuqurligi', 'ambient', 'gradient', '', '["#091418", "#0F2933", "#1A4552"]'::jsonb),
    ('Tungi O''rmon', 'emerald', 'gradient', '', '["#070D0B", "#132920", "#1F4435"]'::jsonb)
ON CONFLICT DO NOTHING;
