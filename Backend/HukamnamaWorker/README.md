# NitVaak Hukamnama Worker

This Worker polls SGPC's official Daily Mukhwak WordPress API during the Amritsar morning, matches the first official Gurbani paragraph against a compact index derived from the pinned Shabad OS 4.8.7 database, and publishes uniquely verified stable identifiers together with SGPC's Punjabi explanation and English translation.

It never publishes a copied Gurbani body and never guesses when parsing or matching fails. The app resolves the canonical Gurbani locally from the pinned Shabad OS corpus; SGPC remains the source of its accompanying explanations.

## Local setup

From the repository root, install `NitVaak/Data/Sources/gurbani.sqlite` first. Then:

```bash
cd Backend/HukamnamaWorker
npm install
npm run build:index
npm run db:migrate:local
npm run db:seed:local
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
npx wrangler deploy
```

Cron expressions are UTC. The two configured triggers cover 04:30–09:15 in Asia/Kolkata at fifteen-minute intervals. Once a date is verified, later triggers stop before contacting SGPC.

After deployment, set the iOS build setting `NITVAAK_HUKAMNAMA_BASE_URL` to the Worker's HTTPS origin, without a trailing slash.
