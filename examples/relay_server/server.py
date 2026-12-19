#!/usr/bin/env python3
"""Minimal zero-dependency HTTP matchmaking & 2-player relay server for Chess.rblx.

Works on Windows, macOS, Linux, and Android Termux using only the Python 3
standard library.

Usage:
    python3 examples/relay_server/server.py --port 8080

Expose publicly without port forwarding using Cloudflare Quick Tunnels:
    cloudflared tunnel --url http://localhost:8080
"""

from __future__ import annotations

import argparse
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
import random
import threading
import time
import urllib.parse

ROOMS_LOCK = threading.Lock()
ROOMS: dict[str, list[dict]] = {}
CHAT_ROOMS: dict[str, list[dict]] = {}
QUEUE_WAITING: dict[tuple[str, str], list[dict]] = {}
QUEUE_MATCHED: dict[str, dict] = {}
QUEUE_TTL_SEC = 90.0


def _purge_stale_queue(now: float) -> None:
    empty_keys = []
    for key, bucket in QUEUE_WAITING.items():
        bucket[:] = [t for t in bucket if (now - float(t.get("ts", 0))) <= QUEUE_TTL_SEC]
        if not bucket:
            empty_keys.append(key)
    for key in empty_keys:
        QUEUE_WAITING.pop(key, None)
    stale_matched = [pid for pid, m in QUEUE_MATCHED.items() if (now - float(m.get("_ts", now))) > QUEUE_TTL_SEC]
    for pid in stale_matched:
        QUEUE_MATCHED.pop(pid, None)


class RelayHandler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def _read_json_body(self) -> tuple[dict | None, str | None]:
        try:
            length = int(self.headers.get("Content-Length", "0"))
        except ValueError:
            length = 0
        raw = self.rfile.read(length) if length > 0 else b"{}"
        try:
            data = json.loads(raw.decode("utf-8"))
        except (UnicodeDecodeError, json.JSONDecodeError) as exc:
            return None, f"invalid json: {exc}"
        if not isinstance(data, dict):
            return None, "json payload must be an object"
        return data, None

    def _send_json(self, status: int, payload: object) -> None:
        raw = json.dumps(payload, separators=(",", ":")).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(raw)))
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Methods", "GET, POST, DELETE, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type, Accept")
        self.end_headers()
        self.wfile.write(raw)

    def do_OPTIONS(self) -> None:  # noqa: N802
        self._send_json(200, {"ok": True})

    def do_GET(self) -> None:  # noqa: N802
        parsed = urllib.parse.urlparse(self.path)
        parts = [p for p in parsed.path.split("/") if p]

        if parsed.path in ("/", "/health"):
            with ROOMS_LOCK:
                _purge_stale_queue(time.time())
                summary = {rid: len(mvs) for rid, mvs in ROOMS.items()}
                q_cnt = sum(len(b) for b in QUEUE_WAITING.values())
            self._send_json(200, {"ok": True, "rooms": summary, "queued": q_cnt})
            return

        if len(parts) == 2 and parts[0] == "queue" and parts[1] == "poll":
            qs = urllib.parse.parse_qs(parsed.query)
            player = (qs.get("player") or [""])[0].strip()
            if not player:
                self._send_json(400, {"ok": False, "error": "missing player"})
                return
            now = time.time()
            with ROOMS_LOCK:
                _purge_stale_queue(now)
                matched = QUEUE_MATCHED.pop(player, None)
                if matched:
                    out = {k: v for k, v in matched.items() if k != "_ts"}
                    self._send_json(200, out)
                    return
                for bucket in QUEUE_WAITING.values():
                    for ticket in bucket:
                        if ticket["playerId"] == player:
                            ticket["ts"] = now
                            self._send_json(200, {"ok": True, "status": "waiting", "waiting": len(bucket)})
                            return
            self._send_json(200, {"ok": True, "status": "idle"})
            return

        if len(parts) == 3 and parts[0] == "rooms" and parts[2] == "moves":
            room_id = urllib.parse.unquote(parts[1])
            qs = urllib.parse.parse_qs(parsed.query)
            try:
                after = int((qs.get("after") or ["0"])[0])
            except ValueError:
                after = 0
            player = (qs.get("player") or [""])[0]

            with ROOMS_LOCK:
                moves = list(ROOMS.get(room_id, []))

            for mv in moves:
                mv_ply = int(mv.get("ply", 0))
                mv_player = str(mv.get("playerId", ""))
                if mv_ply > after and (not player or not mv_player or mv_player != player):
                    self._send_json(200, mv)
                    return

            self._send_json(200, {})
            return

        if len(parts) == 3 and parts[0] == "rooms" and parts[2] == "chat":
            room_id = urllib.parse.unquote(parts[1])
            qs = urllib.parse.parse_qs(parsed.query)
            try:
                after = int((qs.get("after") or ["0"])[0])
            except ValueError:
                after = 0
            player = (qs.get("player") or [""])[0]

            with ROOMS_LOCK:
                chats = list(CHAT_ROOMS.get(room_id, []))

            unread = [
                c for c in chats
                if int(c.get("id", 0)) > after and (not player or not c.get("playerId") or str(c.get("playerId")) != player)
            ]
            self._send_json(200, {"messages": unread})
            return

        self._send_json(404, {"error": "not found"})

    def do_POST(self) -> None:  # noqa: N802
        parsed = urllib.parse.urlparse(self.path)
        parts = [p for p in parsed.path.split("/") if p]

        if len(parts) == 2 and parts[0] == "queue" and parts[1] == "join":
            data, err = self._read_json_body()
            if err or data is None:
                self._send_json(400, {"ok": False, "error": err or "invalid json"})
                return
            player = str(data.get("playerId", "") or "").strip()[:64]
            variant = str(data.get("variant", "standard") or "standard").strip()[:32]
            tc = str(data.get("timeControl", "5+0") or "5+0").strip()[:32]
            if not player:
                self._send_json(400, {"ok": False, "error": "missing playerId"})
                return
            now = time.time()
            with ROOMS_LOCK:
                _purge_stale_queue(now)
                QUEUE_MATCHED.pop(player, None)
                for bucket in QUEUE_WAITING.values():
                    bucket[:] = [t for t in bucket if t["playerId"] != player]
                key = (variant, tc)
                bucket = QUEUE_WAITING.setdefault(key, [])
                if bucket:
                    opp = bucket.pop(0)
                    if not bucket:
                        QUEUE_WAITING.pop(key, None)
                    room_id = f"m_{int(now * 1000):x}_{random.randint(1000, 9999)}"
                    opp_side = random.choice((1, -1))
                    my_side = -opp_side
                    seed = int(data["seed"]) % 960 if data.get("seed") is not None else random.randint(0, 959)
                    ROOMS[room_id] = []
                    CHAT_ROOMS[room_id] = []
                    QUEUE_MATCHED[opp["playerId"]] = {
                        "ok": True,
                        "status": "matched",
                        "roomId": room_id,
                        "side": opp_side,
                        "opponentId": player,
                        "variant": variant,
                        "timeControl": tc,
                        "seed": seed,
                        "_ts": now,
                    }
                    self._send_json(200, {
                        "ok": True,
                        "status": "matched",
                        "roomId": room_id,
                        "side": my_side,
                        "opponentId": opp["playerId"],
                        "variant": variant,
                        "timeControl": tc,
                        "seed": seed,
                    })
                    return
                bucket.append({"playerId": player, "variant": variant, "timeControl": tc, "ts": now})
                waiting = len(bucket)
            self._send_json(200, {"ok": True, "status": "waiting", "playerId": player, "variant": variant, "timeControl": tc, "waiting": waiting})
            return

        if len(parts) == 2 and parts[0] == "queue" and parts[1] == "cancel":
            data, _ = self._read_json_body()
            player = str((data or {}).get("playerId", "") or "").strip()[:64]
            if player:
                with ROOMS_LOCK:
                    QUEUE_MATCHED.pop(player, None)
                    for bucket in QUEUE_WAITING.values():
                        bucket[:] = [t for t in bucket if t["playerId"] != player]
            self._send_json(200, {"ok": True, "status": "cancelled"})
            return

        if len(parts) == 3 and parts[0] == "rooms" and parts[2] == "reset":
            room_id = urllib.parse.unquote(parts[1])
            with ROOMS_LOCK:
                ROOMS[room_id] = []
                CHAT_ROOMS[room_id] = []
            self._send_json(200, {"ok": True, "roomId": room_id})
            return

        if len(parts) == 3 and parts[0] == "rooms" and parts[2] == "chat":
            room_id = urllib.parse.unquote(parts[1])
            data, err = self._read_json_body()
            if err or data is None:
                self._send_json(400, {"error": err or "invalid json"})
                return

            text = str(data.get("text", "") or "").strip()
            if not text:
                self._send_json(400, {"error": "missing 'text' field"})
                return
            text = text[:240]

            with ROOMS_LOCK:
                room_chats = CHAT_ROOMS.setdefault(room_id, [])
                next_id = (int(room_chats[-1]["id"]) + 1) if room_chats else 1
                msg = {
                    "id": next_id,
                    "roomId": room_id,
                    "playerId": str(data.get("playerId", "")),
                    "text": text,
                    "quickId": str(data.get("quickId", "")),
                    "ts": round(time.time(), 3),
                }
                room_chats.append(msg)
                if len(room_chats) > 200:
                    CHAT_ROOMS[room_id] = room_chats[-200:]

            print(
                f"[{time.strftime('%H:%M:%S')}] room={room_id} chat#{next_id} "
                f"player={msg['playerId'] or '-'}: {text}",
                flush=True,
            )
            self._send_json(200, {"ok": True, "id": next_id, "message": msg})
            return

        if len(parts) == 3 and parts[0] == "rooms" and parts[2] == "moves":
            room_id = urllib.parse.unquote(parts[1])
            data, err = self._read_json_body()
            if err or data is None:
                self._send_json(400, {"error": err or "invalid json"})
                return

            if not data.get("uci"):
                self._send_json(400, {"error": "missing 'uci' field"})
                return

            try:
                ply = int(data.get("ply", 0))
            except (TypeError, ValueError):
                ply = 0

            record = {
                "roomId": room_id,
                "playerId": str(data.get("playerId", "")),
                "ply": ply,
                "uci": str(data.get("uci", "")),
                "san": str(data.get("san", "")),
                "fen": str(data.get("fen", "")),
                "ts": round(time.time(), 3),
            }

            with ROOMS_LOCK:
                room_moves = ROOMS.setdefault(room_id, [])
                for idx, existing in enumerate(room_moves):
                    if existing.get("ply") == ply and existing.get("playerId") == record["playerId"]:
                        room_moves[idx] = record
                        break
                else:
                    room_moves.append(record)
                    room_moves.sort(key=lambda m: int(m.get("ply", 0)))

            print(
                f"[{time.strftime('%H:%M:%S')}] room={room_id} ply={ply} "
                f"player={record['playerId'] or '-'} move={record['san'] or record['uci']}",
                flush=True,
            )
            self._send_json(200, {"ok": True, "ply": ply})
            return

        self._send_json(404, {"error": "not found"})

    def do_DELETE(self) -> None:  # noqa: N802
        parsed = urllib.parse.urlparse(self.path)
        parts = [p for p in parsed.path.split("/") if p]
        if len(parts) == 2 and parts[0] == "rooms":
            room_id = urllib.parse.unquote(parts[1])
            with ROOMS_LOCK:
                ROOMS.pop(room_id, None)
                CHAT_ROOMS.pop(room_id, None)
            self._send_json(200, {"ok": True})
            return
        self._send_json(404, {"error": "not found"})

    def log_message(self, format: str, *args: object) -> None:  # noqa: A002
        return


def main() -> None:
    parser = argparse.ArgumentParser(description="Chess.rblx matchmaking & 2-player HTTP relay server")
    parser.add_argument("--host", default="0.0.0.0", help="Bind address (default: 0.0.0.0)")
    parser.add_argument("--port", type=int, default=8080, help="Listen port (default: 8080)")
    args = parser.parse_args()

    server = ThreadingHTTPServer((args.host, args.port), RelayHandler)
    print(f"Chess.rblx relay server listening on http://{args.host}:{args.port}", flush=True)
    print("Tip: run `cloudflared tunnel --url http://localhost:%d` for a free HTTPS URL." % args.port, flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nShutting down relay server.", flush=True)
        server.server_close()


if __name__ == "__main__":
    main()
