# Chess.rblx Online Matchmaking & 2-Player Relay Guide

Play 2-player matches across different devices in **Chess.rblx** using **zero-setup Global Auto-Matchmaking** or private room relays (`src/net/relay.lua`), or test on one PC without any server using the local `writefile`/`readfile` relay.

---

## Option 0 (Default · Zero Setup): Built-In Global Auto-Matchmaking Queue

Out of the box, **Chess.rblx** connects silently to its permanent free Cloudflare Worker + D1 matchmaking relay (`https://chess-rblx.tazgamerz7867.workers.dev`):

1. Pick your mode (**`White`** / **`Black`** for Standard Chess, or **`Fischer 960`** for randomized Chess960 back-rank chess) and clock (**`3+2`**, **`5+0`**, **`5+3`**, **`10+0`**, **`10+5`**, **`15+10`**).
2. Click **`Online`** in the Play sidebar (or press **`Ctrl+K` → `Find Online Match`**).
3. As soon as another player joins the matching `(variant, timeControl)` pool, both players are automatically paired into a shared room, randomly assigned **White vs. Black**, flipped accordingly, and given the identical **Chess960 Scharnagl seed** (`0–959`).
4. **Strict Fair-Play Anti-Cheat Lock:** The moment you enter the queue or a 2P Relay match, **Eval Bar**, **Hint**, **Analyze**, **Undo**, Coach tools, and non-Play tabs are **hidden (`Visible = false`) and locked**. On Checkmate, Draw, Flag, or Resign, Fair Play automatically unlocks and **`Analyze Game`** becomes available for post-game review.

> Want to run your **own** always-online free Cloudflare Worker + D1 backend? Follow **[examples/cloudflare_worker/README.md](../examples/cloudflare_worker/README.md)** (takes ~2 minutes in the Cloudflare Dashboard, zero terminal or server fees required).

---

## Option 1 (Self-Hosted Terminal): Free Cloudflare Quick Tunnel (`cloudflared`)

**Cloudflare Quick Tunnels** give you a free public `https://*.trycloudflare.com` HTTPS URL straight from your terminal — **no Cloudflare account, no domain, and no router port-forwarding required**.

> **How long is the URL valid?**
> A Quick Tunnel URL remains live **for as long as that terminal stays running**. When you press `Ctrl+C` or close the terminal, the tunnel stops and the next run generates a fresh URL. Your last entered URL, Room ID, and Player ID are automatically saved in `ChessRBLX/vault.dat` (`writefile`/`readfile`).

### A. On PC / Mac / Linux

1. **Install Python 3** (usually preinstalled on macOS/Linux) and **`cloudflared`**:
   - **Windows (winget):** `winget install --id Cloudflare.cloudflared`
   - **macOS (Homebrew):** `brew install cloudflared`
   - **Linux (Debian/Ubuntu):** install `cloudflared` from Cloudflare's official package repository.

2. **Terminal 1 — Start the zero-dependency relay server:**
   ```bash
   python3 examples/relay_server/server.py --port 8080
   ```

3. **Terminal 2 — Start the free Cloudflare Quick Tunnel:**
   ```bash
   cloudflared tunnel --url http://localhost:8080
   ```
   Look for the printed URL in the output:
   ```text
   https://example-random-words.trycloudflare.com
   ```
   Copy that `https://...trycloudflare.com` URL and keep **both** terminals open while playing.

---

### B. On Mobile (Android via Termux)

You can host the exact same relay + Cloudflare Quick Tunnel directly from an Android phone using **Termux** (install Termux from F-Droid or GitHub Releases, not the outdated Play Store build):

1. **Update packages and install Python + `cloudflared`:**
   ```bash
   pkg update && pkg upgrade -y
   pkg install -y python cloudflared git
   ```

2. **Grab the repo (or just `server.py`):**
   ```bash
   git clone https://github.com/TheStrongestOfTomorrow/chess-rblx.git
   cd chess-rblx
   ```

3. **Start the relay server in the background and launch the Cloudflare tunnel:**
   ```bash
   python examples/relay_server/server.py --port 8080 &
   cloudflared tunnel --url http://localhost:8080
   ```
   Copy the `https://...trycloudflare.com` URL printed in Termux and share it with your opponent! Keep Termux open in the background (use Termux's **Acquire Wakelock** notification toggle so Android doesn't sleep the process).

---

## Connecting Both Players in Roblox

### Method A — Using the `Ctrl+K` Command Palette (Easiest)

**Player 1 (White):**
1. Press **`Ctrl+K`** (or click **Commands** in the title bar).
2. Run **`Relay: Configure Relay Server URL...`** → paste `https://your-url.trycloudflare.com`.
3. Run **`Relay: Set Relay Room ID...`** → enter any shared room name (e.g., `match-1`).
4. Run **`Relay: Set Relay Player ID...`** → enter `white`.
5. Run **`Relay: Switch to 2-Player Relay Mode`**.

**Player 2 (Black):**
1. Press **`Ctrl+K`** → **`Game: Swap Player Side (White / Black)`** (puts Black at the bottom and locks turn control to Black).
2. Run **`Relay: Configure Relay Server URL...`** → paste the same `https://your-url.trycloudflare.com`.
3. Run **`Relay: Set Relay Room ID...`** → enter the **same** room ID (`match-1`).
4. Run **`Relay: Set Relay Player ID...`** → enter `black` *(must differ from Player 1's ID)*.
5. Run **`Relay: Switch to 2-Player Relay Mode`**.

Once enabled, **Chess.rblx automatically polls every ~1.2 seconds** whenever it is your opponent's turn and applies their move as soon as it arrives!

### Method B — Pre-Configuring via `CHESS_RBLX_CONTEXT`

```lua
-- Player 1 (White)
loadstring(game:HttpGet("https://raw.githubusercontent.com/TheStrongestOfTomorrow/chess-rblx/main/dist/chess.lua"))({
    twoPlayer = true,
    humanSide = 1,
    relayConfig = {
        baseUrl = "https://your-url.trycloudflare.com",
        roomId = "match-1",
        playerId = "white",
    },
})
```

```lua
-- Player 2 (Black)
loadstring(game:HttpGet("https://raw.githubusercontent.com/TheStrongestOfTomorrow/chess-rblx/main/dist/chess.lua"))({
    twoPlayer = true,
    humanSide = -1,
    flipped = true,
    relayConfig = {
        baseUrl = "https://your-url.trycloudflare.com",
        roomId = "match-1",
        playerId = "black",
    },
})
```

---

## Option 2 — Local File Relay (`writefile` / `readfile`, Same Device Only)

Testing with two Roblox clients on the **same PC**? You don't need Python or `cloudflared` at all:

1. In both clients, open `Ctrl+K` → **`Relay: Set Relay Room ID...`** (e.g. `local-test`).
2. Set Player 1's Player ID to `white` and Player 2's Player ID to `black` (`Swap Player Side` on Black).
3. On both clients, run **`Relay: Use Local File Relay (writefile/readfile)`** (or set `baseUrl = "file://local-test"`).

Moves are exchanged locally via `chess-rblx/relay/<roomId>.json` using `writefile` and `readfile`.

---

## Custom HTTP Server API Contract

If you prefer hosting on a VPS, Fly.io, Railway, Render, or custom Cloudflare Worker, implement these JSON routes:

- **`GET /health`** → `200 OK` (`{"ok":true,"queue":0,"rooms":0}`)
- **`POST /queue/join`**
  Request body: `{ "playerId": "p-...", "variant": "standard" | "chess960", "timeControl": "5+3", "seed": 42 }`
  Response when waiting: `200 OK` (`{"ok":true,"status":"waiting","waiting":1}`)
  Response when paired: `200 OK` (`{"ok":true,"status":"matched","roomId":"qm-...","side":1|-1,"opponentId":"p-...","variant":"chess960","timeControl":"5+3","seed":42}`)
- **`GET /queue/poll?player={playerId}`** → same `waiting` / `matched` / `idle` JSON payload
- **`POST /queue/cancel`** (`{"playerId":"p-..."}`) → `200 OK` (`{"ok":true,"status":"cancelled"}`)
- **`POST /rooms/{roomId}/moves`**
  Request body:
  ```json
  { "roomId": "match-1", "playerId": "white", "ply": 1, "uci": "e2e4", "san": "e4", "fen": "..." }
  ```
  Response: `200 OK` (`{"ok":true}`)

- **`GET /rooms/{roomId}/moves?after={ply}&player={playerId}`**
  Response when opponent moved (`move.ply > after` and `move.playerId != playerId`):
  ```json
  { "ply": 2, "playerId": "black", "uci": "e7e5", "san": "e5" }
  ```
  Response when waiting: `200 OK` with `{}`.

- **`POST /rooms/{roomId}/chat`** / **`GET /rooms/{roomId}/chat?after={id}&player={playerId}`** → two-way room chat (plus `__RESIGN__:<result>` end-of-game broadcast).

---

## Troubleshooting

- **Roblox Studio `HttpService` error (`Http requests are not enabled`):** Enable **Game Settings → Security → Allow HTTP Requests** in Studio. (Note: live Roblox servers do not allow client `LocalScript` `HttpService` calls; executors use `request()` / `http_request()`.)
- **Both players get their own move echoed back:** Make sure **Player ID** differs between the two clients (e.g., `white` vs. `black`).
- **Tunnel stopped working:** Verify both `server.py` and `cloudflared` are still running, copy the new `*.trycloudflare.com` URL if restarted, and update it via `Ctrl+K → Relay: Configure Relay Server URL...`.
