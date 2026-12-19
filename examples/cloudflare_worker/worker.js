// examples/cloudflare_worker/worker.js
// Free Cloudflare Worker + D1 global matchmaking & 2-player relay for Chess.rblx.
// Binding required: D1 Database named `DB`

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET, POST, DELETE, OPTIONS",
  "Access-Control-Allow-Headers": "Content-Type, Accept",
};

function json(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "Content-Type": "application/json; charset=utf-8", ...CORS },
  });
}

let schemaReady = false;
async function ensureSchema(db) {
  if (schemaReady) return;
  await db.batch([
    db.prepare(`CREATE TABLE IF NOT EXISTS queue_tickets (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      player_id TEXT UNIQUE NOT NULL,
      variant TEXT NOT NULL DEFAULT 'standard',
      time_control TEXT NOT NULL DEFAULT '5+0',
      status TEXT NOT NULL DEFAULT 'waiting',
      room_id TEXT,
      side INTEGER,
      opponent_id TEXT,
      seed INTEGER,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL
    )`),
    db.prepare(`CREATE TABLE IF NOT EXISTS moves (
      room_id TEXT NOT NULL,
      ply INTEGER NOT NULL,
      uci TEXT NOT NULL,
      san TEXT DEFAULT '',
      fen TEXT DEFAULT '',
      player_id TEXT DEFAULT '',
      ts INTEGER NOT NULL,
      PRIMARY KEY (room_id, ply, player_id)
    )`),
    db.prepare(`CREATE TABLE IF NOT EXISTS chats (
      room_id TEXT NOT NULL,
      seq INTEGER NOT NULL,
      player_id TEXT DEFAULT '',
      text TEXT NOT NULL,
      quick_id TEXT DEFAULT '',
      ts INTEGER NOT NULL,
      PRIMARY KEY (room_id, seq)
    )`),
  ]);
  schemaReady = true;
}

export default {
  async fetch(request, env) {
    if (request.method === "OPTIONS") return json({ ok: true });
    if (!env.DB) return json({ ok: false, error: "D1 binding 'DB' not configured" }, 500);
    await ensureSchema(env.DB);

    const url = new URL(request.url);
    const parts = url.pathname.split("/").filter(Boolean);
    const now = Date.now();

    if (url.pathname === "/" || url.pathname === "/health") {
      return json({ ok: true, service: "chess-rblx-relay", storage: "d1", ts: now });
    }

    // POST /queue/join  { playerId, variant, timeControl }
    if (request.method === "POST" && parts[0] === "queue" && parts[1] === "join") {
      const body = await request.json().catch(() => ({}));
      const playerId = String(body.playerId || "").trim().slice(0, 64);
      const variant = String(body.variant || "standard").replace(/[^a-zA-Z0-9_-]/g, "") || "standard";
      const tc = String(body.timeControl || "5+0").replace(/[^a-zA-Z0-9+_-]/g, "") || "5+0";
      if (!playerId) return json({ ok: false, error: "missing playerId" }, 400);

      await env.DB.prepare("DELETE FROM queue_tickets WHERE updated_at < ?1").bind(now - 90000).run();
      await env.DB.prepare("DELETE FROM queue_tickets WHERE player_id = ?1").bind(playerId).run();

      const cand = await env.DB.prepare(
        "SELECT id, player_id FROM queue_tickets WHERE status='waiting' AND variant=?1 AND time_control=?2 AND player_id!=?3 ORDER BY created_at ASC LIMIT 1"
      ).bind(variant, tc, playerId).first();

      if (cand) {
        const roomId = `m_${now.toString(36)}_${Math.random().toString(36).slice(2, 6)}`;
        const oppSide = Math.random() < 0.5 ? 1 : -1;
        const mySide = -oppSide;
        const seed = Math.floor(Math.random() * 960);

        const claimed = await env.DB.prepare(
          "UPDATE queue_tickets SET status='matched', room_id=?1, side=?2, opponent_id=?3, seed=?4, updated_at=?5 WHERE id=?6 AND status='waiting'"
        ).bind(roomId, oppSide, playerId, seed, now, cand.id).run();

        if (claimed.meta && claimed.meta.changes > 0) {
          return json({ ok: true, status: "matched", roomId, side: mySide, opponentId: cand.player_id, variant, timeControl: tc, seed });
        }
      }

      await env.DB.prepare(
        "INSERT INTO queue_tickets (player_id, variant, time_control, status, created_at, updated_at) VALUES (?1, ?2, ?3, 'waiting', ?4, ?4)"
      ).bind(playerId, variant, tc, now).run();

      const waitingRes = await env.DB.prepare(
        "SELECT COUNT(*) AS cnt FROM queue_tickets WHERE status='waiting' AND variant=?1 AND time_control=?2"
      ).bind(variant, tc).first();

      return json({ ok: true, status: "waiting", playerId, variant, timeControl: tc, waiting: Number(waitingRes?.cnt || 1) });
    }

    // GET /queue/poll?player=<playerId>
    if (request.method === "GET" && parts[0] === "queue" && parts[1] === "poll") {
      const playerId = String(url.searchParams.get("player") || "").trim().slice(0, 64);
      if (!playerId) return json({ ok: false, error: "missing player" }, 400);

      const ticket = await env.DB.prepare(
        "SELECT id, variant, time_control, status, room_id, side, opponent_id, seed FROM queue_tickets WHERE player_id=?1"
      ).bind(playerId).first();

      if (!ticket) return json({ ok: true, status: "idle" });

      if (ticket.status === "matched") {
        await env.DB.prepare("DELETE FROM queue_tickets WHERE id=?1").bind(ticket.id).run();
        return json({
          ok: true,
          status: "matched",
          roomId: ticket.room_id,
          side: Number(ticket.side),
          opponentId: ticket.opponent_id,
          variant: ticket.variant,
          timeControl: ticket.time_control,
          seed: Number(ticket.seed || 0),
        });
      }

      await env.DB.prepare("UPDATE queue_tickets SET updated_at=?1 WHERE id=?2").bind(now, ticket.id).run();
      const cntRow = await env.DB.prepare(
        "SELECT COUNT(*) AS cnt FROM queue_tickets WHERE status='waiting' AND variant=?1 AND time_control=?2"
      ).bind(ticket.variant, ticket.time_control).first();
      return json({ ok: true, status: "waiting", waiting: Number(cntRow?.cnt || 1) });
    }

    // POST /queue/cancel  { playerId }
    if (request.method === "POST" && parts[0] === "queue" && parts[1] === "cancel") {
      const body = await request.json().catch(() => ({}));
      const playerId = String(body.playerId || "").trim().slice(0, 64);
      if (playerId) {
        await env.DB.prepare("DELETE FROM queue_tickets WHERE player_id=?1").bind(playerId).run();
      }
      return json({ ok: true, status: "cancelled" });
    }

    // /rooms/:id/...
    if (parts[0] === "rooms" && parts[1]) {
      const roomId = decodeURIComponent(parts[1]).slice(0, 64);

      if (parts[2] === "moves") {
        if (request.method === "POST") {
          const body = await request.json().catch(() => ({}));
          if (!body.uci) return json({ ok: false, error: "missing uci" }, 400);
          const ply = Number(body.ply || 0);
          const pid = String(body.playerId || "");
          await env.DB.prepare(
            "INSERT OR REPLACE INTO moves (room_id, ply, uci, san, fen, player_id, ts) VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7)"
          ).bind(roomId, ply, String(body.uci), String(body.san || ""), String(body.fen || ""), pid, now).run();
          return json({ ok: true, ply });
        }
        if (request.method === "GET") {
          const after = Number(url.searchParams.get("after") || 0);
          const player = String(url.searchParams.get("player") || "");
          const rows = await env.DB.prepare(
            "SELECT room_id AS roomId, ply, uci, san, fen, player_id AS playerId, ts FROM moves WHERE room_id=?1 AND ply>?2 ORDER BY ply ASC"
          ).bind(roomId, after).all();
          const moves = (rows.results || []).filter((m) => !player || !m.playerId || m.playerId !== player);
          return json({ ok: true, roomId, moves });
        }
      }

      if (parts[2] === "chat") {
        if (request.method === "POST") {
          const body = await request.json().catch(() => ({}));
          const text = String(body.text || "").trim().slice(0, 240);
          if (!text) return json({ ok: false, error: "missing text" }, 400);
          const last = await env.DB.prepare("SELECT COALESCE(MAX(seq), 0) AS mx FROM chats WHERE room_id=?1").bind(roomId).first();
          const seq = Number(last?.mx || 0) + 1;
          const pid = String(body.playerId || "");
          const qid = String(body.quickId || "");
          await env.DB.prepare(
            "INSERT INTO chats (room_id, seq, player_id, text, quick_id, ts) VALUES (?1, ?2, ?3, ?4, ?5, ?6)"
          ).bind(roomId, seq, pid, text, qid, now).run();
          return json({ ok: true, id: seq, seq, message: { id: seq, roomId, playerId: pid, text, quickId: qid, ts: now } });
        }
        if (request.method === "GET") {
          const after = Number(url.searchParams.get("after") || 0);
          const player = String(url.searchParams.get("player") || "");
          const rows = await env.DB.prepare(
            "SELECT seq AS id, seq, room_id AS roomId, player_id AS playerId, text, quick_id AS quickId, ts FROM chats WHERE room_id=?1 AND seq>?2 ORDER BY seq ASC"
          ).bind(roomId, after).all();
          const messages = (rows.results || []).filter((c) => !player || !c.playerId || c.playerId !== player);
          return json({ ok: true, messages });
        }
      }

      if (request.method === "POST" && parts[2] === "reset") {
        await env.DB.batch([
          env.DB.prepare("DELETE FROM moves WHERE room_id=?1").bind(roomId),
          env.DB.prepare("DELETE FROM chats WHERE room_id=?1").bind(roomId),
        ]);
        return json({ ok: true, roomId });
      }

      if (request.method === "DELETE" && parts.length === 2) {
        await env.DB.batch([
          env.DB.prepare("DELETE FROM moves WHERE room_id=?1").bind(roomId),
          env.DB.prepare("DELETE FROM chats WHERE room_id=?1").bind(roomId),
        ]);
        return json({ ok: true });
      }
    }

    return json({ ok: false, error: "not found" }, 404);
  },
};
