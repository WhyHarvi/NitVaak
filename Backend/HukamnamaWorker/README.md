# NitVaak Hukamnama Worker

This Worker polls SGPC's official Daily Mukhwak WordPress API during the Amritsar morning, matches the first official Gurbani paragraph against a compact index derived from the pinned Shabad OS 4.8.7 database, and publishes only uniquely verified stable identifiers.

It never publishes SGPC body text and never guesses when parsing or matching fails.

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

Wrangler automatic provisioning creates the D1 database when the Worker is first deployed and writes its ID back to `wrangler.jsonc`. Apply the schema, generate and load the fingerprint index, then deploy:

```bash
npx wrangler deploy
npx wrangler d1 migrations apply nitvaak-hukamnama --remote
npx wrangler d1 execute nitvaak-hukamnama --remote --file seed/shabad-index.sql
npx wrangler deploy
```

Cron expressions are UTC. The two configured triggers cover 04:30–09:15 in Asia/Kolkata at fifteen-minute intervals. Once a date is verified, later triggers stop before contacting SGPC.

After deployment, set the iOS build setting `NITVAAK_HUKAMNAMA_BASE_URL` to the Worker's HTTPS origin, without a trailing slash.
