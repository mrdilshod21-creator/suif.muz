import cors from 'cors';
import express, { type ErrorRequestHandler } from 'express';
import rateLimit from 'express-rate-limit';
import helmet from 'helmet';
import { ZodError } from 'zod';
import { config } from './config';
import { HttpError } from './errors';
import { admin } from './supabase';
import { chartsRouter } from './routes/charts';
import { meRouter } from './routes/me';
import { searchRouter } from './routes/search';
import { tracksRouter } from './routes/tracks';

export const app = express();

app.use(helmet());
app.use(cors({ origin: config.corsOrigins }));
app.use(express.json({ limit: '1mb' }));
app.use(
  rateLimit({
    windowMs: 60_000,
    limit: 240,
    standardHeaders: 'draft-7',
    legacyHeaders: false,
    message: { error: { code: 'RATE_LIMITED', message: "Juda ko'p so'rov" } },
  }),
);

app.get('/health', (_req, res) => {
  res.json({ status: 'ok', time: new Date().toISOString() });
});

/** Bazaga ulanish va sxema qo'llanganini tekshiradi. */
app.get('/health/deep', async (_req, res) => {
  // HEAD so'rovida xato kodi yo'qoladi, shuning uchun oddiy select ishlatiladi.
  const { error } = await admin.from('tracks').select('youtube_id').limit(1);
  const db = !error
    ? 'ok'
    : error.code === '42P01' || error.code === 'PGRST205'
      ? 'schema_missing'
      : `error:${error.code ?? 'unknown'}`;
  res.status(db === 'ok' ? 200 : 503).json({ status: db === 'ok' ? 'ok' : 'degraded', db });
});

app.use('/api', searchRouter, tracksRouter, chartsRouter, meRouter);

app.use((_req, res) => {
  res.status(404).json({ error: { code: 'NOT_FOUND', message: 'Topilmadi' } });
});

const errorHandler: ErrorRequestHandler = (err, _req, res, _next) => {
  if (err instanceof ZodError) {
    res.status(400).json({
      error: { code: 'VALIDATION', message: "Noto'g'ri so'rov", details: err.flatten() },
    });
    return;
  }
  if (err instanceof HttpError) {
    res.status(err.status).json({ error: { code: err.code, message: err.message } });
    return;
  }
  if (err instanceof SyntaxError && 'body' in err) {
    res.status(400).json({ error: { code: 'BAD_JSON', message: "JSON noto'g'ri" } });
    return;
  }
  console.error('[unhandled]', err);
  res.status(500).json({ error: { code: 'INTERNAL', message: 'Ichki server xatosi' } });
};
app.use(errorHandler);

if (require.main === module) {
  app.listen(config.port, () => {
    console.log(`suiz.myz backend: http://localhost:${config.port}`);
  });
}
