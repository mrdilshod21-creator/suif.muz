import path from 'node:path';
import dotenv from 'dotenv';
import { z } from 'zod';

// backend/.env (cwd'ga bog'liq emas)
dotenv.config({ path: path.resolve(__dirname, '..', '.env') });

const clean = (v: string | undefined) =>
  v?.trim().replace(/^["']|["']$/g, '') || undefined;

const raw = {
  SUPABASE_URL: clean(process.env.SUPABASE_URL),
  SUPABASE_PUBLISHABLE_KEY: clean(process.env.SUPABASE_PUBLISHABLE_KEY),
  SUPABASE_SECRET_KEY: clean(process.env.SUPABASE_SECRET_KEY),
  SUPABASE_JWKS_URL: clean(process.env.SUPABASE_JWKS_URL),
  YOUTUBE_API_KEY: clean(process.env.YOUTUBE_API_KEY),
  PORT: clean(process.env.PORT),
  CORS_ORIGINS: clean(process.env.CORS_ORIGINS),
};

const schema = z.object({
  SUPABASE_URL: z.string().url(),
  SUPABASE_PUBLISHABLE_KEY: z.string().min(10),
  SUPABASE_SECRET_KEY: z.string().min(10),
  SUPABASE_JWKS_URL: z.string().url().optional(),
  YOUTUBE_API_KEY: z.string().min(10),
  PORT: z.coerce.number().int().min(1).max(65535).default(8080),
  CORS_ORIGINS: z.string().default('*'),
});

const parsed = schema.safeParse(raw);
if (!parsed.success) {
  const missing = parsed.error.issues.map((i) => i.path.join('.')).join(', ');
  // Qiymatlarni hech qachon chiqarmaymiz, faqat nomlarni.
  console.error(`[config] backend/.env da xato yoki yetishmayotgan o'zgaruvchilar: ${missing}`);
  process.exit(1);
}

const env = parsed.data;
const supabaseUrl = env.SUPABASE_URL.replace(/\/+$/, '');

export const config = {
  port: env.PORT,
  supabaseUrl,
  publishableKey: env.SUPABASE_PUBLISHABLE_KEY,
  secretKey: env.SUPABASE_SECRET_KEY,
  // .env dagi URL oxirida tasodifan nuqta qolgan bo'lishi mumkin ("jwks.json.")
  jwksUrl: (env.SUPABASE_JWKS_URL ?? `${supabaseUrl}/auth/v1/.well-known/jwks.json`).replace(
    /\.+$/,
    '',
  ),
  jwtIssuer: `${supabaseUrl}/auth/v1`,
  youtubeApiKey: env.YOUTUBE_API_KEY,
  corsOrigins:
    env.CORS_ORIGINS === '*' ? '*' : env.CORS_ORIGINS.split(',').map((s) => s.trim()),
} as const;
