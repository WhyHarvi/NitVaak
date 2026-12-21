# NitVaak Hukamnama Worker

This Worker polls SGPC's official Daily Mukhwak WordPress API during the Amritsar morning, matches the first official Gurbani paragraph against a compact index derived from the pinned Shabad OS 4.8.7 database, and publishes uniquely verified stable identifiers together with SGPC's Punjabi explanation and English translation.

It never publishes a copied Gurbani body and never guesses when parsing or matching fails. The app resolves the canonical Gurbani locally from the pinned Shabad OS corpus; SGPC remains the source of its accompanying explanations.

A Hukamnama that isn't exactly one database entry is matched line by line instead (`src/clauses.ts`): every clause between ॥ marks must equal one unbroken run of the corpus on the stated Ang, in exactly one place. This covers a salok with its pauri, a repeated section heading, and part of a longer entry. With `ALLOW_SPELLING_VARIANTS` on, one clause may also be spelled differently, by at most one letter in length, when every other clause matches; the app shows the Shabad OS text either way.

`/v1` serves app 1.0, which can only show one whole database entry, so it leaves out Hukamnamas made of several entries or part of one. `/v2` includes them. `GET /v2/hukamnama/{today,latest,YYYY-MM-DD}` and `/available?month=YYYY-MM` take the same form in both.

## Local setup

From the repository root, install `NitVaak/Data/Sources/gurbani.sqlite` first. Then:

```bash
cd Backend/HukamnamaWorker
npm install
npm run build:index
npm run db:migrate:local
npm run db:seed:local
npm run db:seed-clauses:local
npm test
npm run check
```

Run locally with scheduled-event support:

```bash
npx wrangler dev --test-scheduled
```

The public routes are:

- `GET /health`
- `GET /v1/hukamnama/today`
- `GET /v1/hukamnama/YYYY-MM-DD`

## Deployment

The deployed endpoint is:

```text
https://nitvaak-hukamnama.harvicustom.workers.dev
```

The provisioned D1 database ID is recorded in `wrangler.jsonc`, making remote preview and maintenance commands reproducible. If the backend is recreated in another Cloudflare account, create or provision a replacement D1 database, update that ID, then apply the schema and load the fingerprint index:

```bash
npx wrangler d1 migrations apply nitvaak-hukamnama --remote
npx wrangler d1 execute nitvaak-hukamnama --remote --file seed/shabad-index.sql
npx wrangler d1 execute nitvaak-hukamnama --remote --file seed/clause-index.sql
npx wrangler deploy
```

Cron expressions are UTC. The two configured triggers cover 04:30–09:15 in Asia/Kolkata at fifteen-minute intervals. Once a date is verified, later triggers stop before contacting SGPC. Each run that does contact SGPC also fills in the last few days if any are missing.

After deployment, set the iOS build setting `NITVAAK_HUKAMNAMA_BASE_URL` to the Worker's HTTPS origin, without a trailing slash.
