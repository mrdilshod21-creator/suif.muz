/** Flutter `TrackModel.fromMap` bilan mos (snake_case). */
export interface Track {
  youtube_id: string;
  title: string;
  artist: string;
  duration_sec: number;
  thumb_url: string | null;
  avg_rating: number;
  rating_count: number;
  has_subtitle: boolean;
}

export interface AuthUser {
  id: string;
  token: string;
  isAnonymous: boolean;
  email?: string;
}
