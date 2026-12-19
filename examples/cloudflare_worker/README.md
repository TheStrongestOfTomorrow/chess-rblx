# Chess.rblx Free Cloudflare Worker + D1 Global Relay

Host your own **100% free ($0)** global HTTP matchmaking & 2-player move/chat relay on Cloudflare Workers + D1 SQLite — works from any browser or mobile phone with zero CLI setup!

## Dashboard Setup (2 minutes, $0 Free Tier)

1. Log into [Cloudflare Dashboard](https://dash.cloudflare.com/) -> **Storage & Databases -> D1 SQL database -> Create database** (e.g. `chess-rblx-db`).
2. Open **Compute (Workers) -> Workers & Pages -> Create -> Start with Hello World!**, name it (e.g. `chess-rblx`), and deploy.
3. Open your new Worker's **Settings -> Bindings -> Add binding -> D1 database**:
   - **Variable name**: `DB` (exact uppercase)
   - **D1 database**: select `chess-rblx-db`
4. Click **Edit code** (`</>`) on the Worker, paste `worker.js` from this folder, and click **Deploy**.
5. Visit `https://<your-worker>.<subdomain>.workers.dev/health` — you should see `{"ok":true,"service":"chess-rblx-relay","storage":"d1",...}`.

Tables (`queue_tickets`, `moves`, `chats`) are created automatically on first request!

## Endpoints

| Method | Path | Purpose |
| --- | --- | --- |
| `GET` | `/health` | Health check (`{ ok: true, storage: "d1" }`) |
| `POST` | `/queue/join` | Join matchmaking queue (`playerId`, `variant`, `timeControl`) |
| `GET` | `/queue/poll?player=` | Poll matchmaking status (`waiting` / `matched`) |
| `POST` | `/queue/cancel` | Leave matchmaking queue |
| `POST` / `GET` | `/rooms/:id/moves` | Post move or fetch moves after `ply` |
| `POST` / `GET` | `/rooms/:id/chat` | Send or fetch opponent chat messages |
| `POST` / `DELETE` | `/rooms/:id(/reset)` | Clear room moves & chat |
