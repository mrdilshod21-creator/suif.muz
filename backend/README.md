# suiz.myz Backend

Node.js + TypeScript (Express 5) REST API. Supabase (Auth + Postgres) va YouTube Data API v3 bilan ishlaydi.
Kalitlar `backend/.env` dan o'qiladi (nomlari `.env.example` da).

## Ishga tushirish

```bash
cd backend
npm install
# 1) Supabase SQL Editor'da supabase/migrations/20261126000001_initial_schema.sql ni bajaring
npm run dev        # http://localhost:8080
npm run build && npm start
```

> Windows PowerShell `npm.ps1` ni bloklasa: `npm.cmd install` / `npm.cmd run dev`.

Tekshirish: `GET /health` (server), `GET /health/deep` (baza va sxema).

## `.env` o'zgaruvchilari

| Nomi | Vazifasi |
|---|---|
| `SUPABASE_URL` | Supabase loyiha manzili |
| `SUPABASE_PUBLISHABLE_KEY` | Ommaviy kalit: RLS amal qiladi (View'lar, foydalanuvchi amallari) |
| `SUPABASE_SECRET_KEY` | Maxfiy kalit: RLS'ni chetlab o'tadi, faqat serverda (trek keshi, profil yaratish) |
| `SUPABASE_JWKS_URL` | Foydalanuvchi JWT imzosini tekshirish (oxiridagi ortiqcha `.` avtomatik olib tashlanadi) |
| `YOUTUBE_API_KEY` | Qidiruv va trek metadatasi (klientga berilmaydi) |
| `PORT`, `CORS_ORIGINS` | Ixtiyoriy |

## API

`Auth` ustunidagi ✔ endpointlar `Authorization: Bearer <Supabase access token>` talab qiladi (mehmon/anonim token ham yaroqli).
Xatolar: `{ "error": { "code", "message" } }`. Trek obyektlari Flutter `TrackModel.fromMap` bilan mos (snake_case).

| Metod | Yo'l | Auth | Tavsif |
|---|---|---|---|
| GET | `/api/search?q=&filter=all\|songs\|clips\|albums&pageToken=` | | YouTube qidiruvi; `q` YouTube havolasi bo'lsa bitta trek qaytadi |
| GET | `/api/tracks/:youtubeId` | | Trek ma'lumoti (bazada bo'lmasa YouTube'dan olib saqlanadi) |
| GET/PUT/DELETE | `/api/tracks/:youtubeId/rating` | ✔ | Mening bahom; PUT `{stars: 1..5}` |
| GET | `/api/tracks/:youtubeId/subtitles?lang=uz` | | Keshlangan subtitrlar |
| PUT | `/api/tracks/:youtubeId/subtitles` | ✔ | `{lang, segments:[{start,end,text}]}` — birinchi yozgan yutadi |
| GET | `/api/charts/weekly`, `/api/charts/monthly` | | TOP-50 (`rank_delta` bilan) |
| GET | `/api/listeners` | | Faol tinglovchilar (faqat `is_public`) |
| GET | `/api/backgrounds` | | Rasmiy fon shablonlari |
| GET/PATCH | `/api/me` | ✔ | Profil; PATCH `{username?, isPublic?, bgTemplateId?}` |
| POST | `/api/history` | ✔ | `{youtubeId, listenedSec >= 30}` |
| GET | `/api/me/history?limit=50` | ✔ | Oxirgi tinglanganlar |

## Xavfsizlik va kvota

- JWT `jose` + JWKS orqali tekshiriladi (issuer va `authenticated` audience).
- Foydalanuvchi amallari foydalanuvchi tokeni bilan bajariladi, shuning uchun RLS ham ishlaydi; maxfiy kalit faqat ishonchli server amallari uchun.
- Trek metadatasi klientdan emas, YouTube'dan olinadi; tinglov vaqti trek davomiyligi bilan cheklanadi.
- `search.list` 100 kvota birligi oladi: 10 daqiqalik kesh va `/api/search` uchun daqiqasiga 30 so'rov limiti bor.
- Yuklab olish (stream) serverda emas, ilovaning o'zida bajariladi.
