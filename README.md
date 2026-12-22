# Our Little Yearbook — 2026

A playful two-person year recap. The first person creates a room and submits answers/photos, then shares an invite link. The second person submits through that link. Answers and photos are only returned by the backend after both participants have submitted.

## Supabase connection

The `.env` file in this package is prefilled with the Project URL and Publishable key supplied by the project owner. The URL must be the project base URL (`https://<project-ref>.supabase.co`), not the REST endpoint ending in `/rest/v1/`.

The publishable key is designed for browser use. Never add a Supabase Secret key or `service_role` key to this frontend project.

## Run locally

1. Install Node.js 20+.
2. In this folder run `npm install`.
3. The `.env` file is already configured.
4. Run the SQL in `supabase.sql` in Supabase → SQL Editor (already completed if following the setup steps).
5. Run `npm run dev` and open the local URL.

## Deploy

Push this folder to a GitHub repository and import it into Vercel. Add `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` as Vercel environment variables using the values in `.env`, then deploy.

## Important privacy note

The invite URL contains a long random room ID. Treat it like a private invitation and only send it to the intended friend. The app uses anonymous access (no account/login). For a production app handling sensitive photos, add participant authentication and tighter per-room storage policies.
