import type { NextFunction, Request, Response } from 'express';
import { createRemoteJWKSet, jwtVerify } from 'jose';
import { config } from './config';
import type { AuthUser } from './types';

declare global {
  // eslint-disable-next-line @typescript-eslint/no-namespace
  namespace Express {
    interface Request {
      user?: AuthUser;
    }
  }
}

// Supabase JWKS (asimmetrik kalitlar) orqali JWT imzosini tekshirish.
const jwks = createRemoteJWKSet(new URL(config.jwksUrl), {
  cooldownDuration: 30_000,
  cacheMaxAge: 10 * 60_000,
});

function unauthorized(res: Response, message: string) {
  res.status(401).json({ error: { code: 'UNAUTHORIZED', message } });
}

export async function requireAuth(req: Request, res: Response, next: NextFunction) {
  const header = req.headers.authorization;
  if (!header?.startsWith('Bearer ')) {
    return unauthorized(res, 'Authorization: Bearer <token> talab qilinadi');
  }
  const token = header.slice(7).trim();

  try {
    const { payload } = await jwtVerify(token, jwks, {
      issuer: config.jwtIssuer,
      audience: 'authenticated',
    });
    if (!payload.sub) return unauthorized(res, 'Token yaroqsiz');

    req.user = {
      id: payload.sub,
      token,
      isAnonymous: payload.is_anonymous === true,
      email: typeof payload.email === 'string' ? payload.email : undefined,
    };
    return next();
  } catch {
    return unauthorized(res, 'Token yaroqsiz yoki muddati tugagan');
  }
}
