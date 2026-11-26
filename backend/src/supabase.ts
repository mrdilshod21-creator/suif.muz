import { createClient } from '@supabase/supabase-js';
import { config } from './config';

const authOpts = { persistSession: false, autoRefreshToken: false, detectSessionInUrl: false };

/** SECRET key: RLS'ni chetlab o'tadi. Faqat serverda, tekshirilgan amallar uchun. */
export const admin = createClient(config.supabaseUrl, config.secretKey, { auth: authOpts });

/** PUBLISHABLE key: anonim, RLS amal qiladi (ommaviy View'lar uchun). */
export const publicClient = createClient(config.supabaseUrl, config.publishableKey, {
  auth: authOpts,
});

/** Foydalanuvchi JWT'si bilan: RLS `auth.uid()` ni to'g'ri ko'radi. */
export const userClient = (token: string) =>
  createClient(config.supabaseUrl, config.publishableKey, {
    auth: authOpts,
    global: { headers: { Authorization: `Bearer ${token}` } },
  });
