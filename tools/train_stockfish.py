#!/usr/bin/env python3
"""
tools/train_stockfish.py
Stockfish-distilled Texel evaluation trainer, UCI match runner, and Elo
calibration tool for chess-rblx (used by GitHub Actions and local tuning).

Usage examples:
  python3 tools/train_stockfish.py --smoke-test
  python3 tools/train_stockfish.py --eval-only --games 12 --sf-elo 1500
  python3 tools/train_stockfish.py --positions 15000 --sf-depth 10 --epochs 200 --apply
"""

from __future__ import annotations

import argparse
import concurrent.futures
import hashlib
import json
import math
import os
import random
import re
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path
from typing import Dict, List, Optional, Tuple


ROOT = Path(__file__).resolve().parent.parent
DEFAULT_OPENINGS_EPD = ROOT / "tools" / "openings.epd"


def find_lua_binary() -> Optional[str]:
    for name in ("luajit", "lua"):
        p = shutil.which(name)
        if p:
            return p
    return None


def find_fastchess(explicit: Optional[str] = None) -> Optional[str]:
    candidates = [
        explicit,
        os.environ.get("FASTCHESS_PATH"),
        shutil.which("fastchess"),
        "/usr/local/bin/fastchess",
        "/usr/bin/fastchess",
        "/tmp/fastchess/fastchess",
    ]
    for c in candidates:
        if c and Path(c).exists() and os.access(c, os.X_OK):
            return str(c)
    return None


def find_stockfish(explicit: Optional[str] = None) -> Optional[str]:
    candidates = [
        explicit,
        os.environ.get("STOCKFISH_PATH"),
        shutil.which("stockfish"),
        "/usr/games/stockfish",
        "/usr/local/bin/stockfish",
        "/usr/bin/stockfish",
    ]
    for c in candidates:
        if c and Path(c).exists():
            return str(c)
    return None


def lua_cmd(script_rel: str, args: List[str]) -> List[str]:
    lua_bin = find_lua_binary()
    if lua_bin:
        return [lua_bin, script_rel, *args]
    runner = (
        "import sys; "
        "from lupa.luajit21 import LuaRuntime; "
        "r = LuaRuntime(unpack_returned_tuples=True); "
        "t = r.table(); "
        "[t.__setitem__(i + 1, v) for i, v in enumerate(sys.argv[2:])]; "
        "r.globals().arg = t; "
        "r.execute(open(sys.argv[1]).read())"
    )
    return [sys.executable, "-c", runner, script_rel, *args]


def run_lua(script_rel: str, args: List[str], stdin_text: Optional[str] = None) -> str:
    env = os.environ.copy()
    if not find_lua_binary() and Path("/tmp/luarunner").exists():
        env["PYTHONPATH"] = "/tmp/luarunner" + (":" + env["PYTHONPATH"] if env.get("PYTHONPATH") else "")
    proc = subprocess.run(
        lua_cmd(script_rel, args),
        cwd=str(ROOT),
        input=stdin_text,
        text=True,
        capture_output=True,
        env=env,
        check=True,
    )
    return proc.stdout


class UCIEngine:
    def __init__(self, cmd: List[str], env: Optional[Dict[str, str]] = None):
        self.proc = subprocess.Popen(
            cmd,
            cwd=str(ROOT),
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
            bufsize=1,
            env=env,
        )
        self.options: Dict[str, str] = {}
        self.send("uci")
        self.wait_for("uciok")

    def send(self, line: str) -> None:
        assert self.proc.stdin is not None
        self.proc.stdin.write(line + "\n")
        self.proc.stdin.flush()

    def wait_for(self, token: str) -> List[str]:
        assert self.proc.stdout is not None
        lines: List[str] = []
        while True:
            line = self.proc.stdout.readline()
            if not line:
                stderr = self.proc.stderr.read() if self.proc.stderr else ""
                raise RuntimeError(f"Engine terminated while waiting for {token}: {stderr}")
            s = line.strip()
            lines.append(s)
            if s == token or s.startswith(token + " "):
                return lines

    def setoption(self, name: str, value: object) -> None:
        self.send(f"setoption name {name} value {value}")

    def isready(self) -> None:
        self.send("isready")
        self.wait_for("readyok")

    def ucinewgame(self) -> None:
        self.send("ucinewgame")
        self.isready()

    def go(
        self,
        fen: Optional[str] = None,
        moves: Optional[List[str]] = None,
        depth: Optional[int] = None,
        movetime_ms: Optional[int] = None,
        nodes: Optional[int] = None,
    ) -> Tuple[str, Optional[int], Optional[int]]:
        pos_cmd = "position " + (f"fen {fen}" if fen else "startpos")
        if moves:
            pos_cmd += " moves " + " ".join(moves)
        self.send(pos_cmd)

        go_parts = ["go"]
        if nodes is not None:
            go_parts.extend(["nodes", str(nodes)])
        if depth is not None:
            go_parts.extend(["depth", str(depth)])
        if movetime_ms is not None:
            go_parts.extend(["movetime", str(movetime_ms)])
        if depth is None and movetime_ms is None and nodes is None:
            go_parts.extend(["movetime", "200"])
        self.send(" ".join(go_parts))

        lines = self.wait_for("bestmove")
        best = lines[-1].split()[1] if len(lines[-1].split()) >= 2 else "0000"
        cp_score: Optional[int] = None
        mate_score: Optional[int] = None
        for ln in lines:
            m_cp = re.search(r"\bscore cp (-?\d+)", ln)
            if m_cp:
                cp_score = int(m_cp.group(1))
                mate_score = None
            m_mate = re.search(r"\bscore mate (-?\d+)", ln)
            if m_mate:
                mate_score = int(m_mate.group(1))
                cp_score = None
        return best, cp_score, mate_score

    def close(self) -> None:
        try:
            self.send("quit")
            self.proc.wait(timeout=3)
        except Exception:
            self.proc.kill()


OPENINGS_POOL = [
    [],
    ["e2e4", "e7e5", "g1f3", "b8c6", "f1b5"],
    ["e2e4", "c7c5", "g1f3", "d7d6", "d2d4", "c5d4", "f3d4"],
    ["e2e4", "e7e6", "d2d4", "d7d5"],
    ["e2e4", "c7c6", "d2d4", "d7d5", "b1c3", "d5e4", "c3e4", "c8f5"],
    ["d2d4", "d7d5", "c2c4", "e7e6"],
    ["d2d4", "d7d5", "c2c4", "c7c6"],
    ["d2d4", "g8f6", "c2c4", "g7g6", "b1c3", "f8g7"],
    ["d2d4", "g8f6", "c2c4", "e7e6", "b1c3", "f8b4"],
    ["c2c4", "e7e5", "b1c3", "g8f6"],
    ["g1f3", "d7d5", "d2d4", "g8f6"],
    ["e2e4", "e7e5", "g1f3", "b8c6", "f1c4", "f8c5"],
]


def spawn_chess_rblx() -> UCIEngine:
    env = os.environ.copy()
    if not find_lua_binary() and Path("/tmp/luarunner").exists():
        env["PYTHONPATH"] = "/tmp/luarunner" + (":" + env["PYTHONPATH"] if env.get("PYTHONPATH") else "")
    return UCIEngine(lua_cmd("tools/uci_engine.lua", []), env=env)


def _ensure_lupa_uci_wrapper() -> str:
    wrapper = Path(tempfile.gettempdir()) / "chess_rblx_fastchess_uci.sh"
    py_exe = sys.executable
    py_path = "/tmp/luarunner" if Path("/tmp/luarunner").exists() else ""
    body = (
        "#!/usr/bin/env bash\n"
        f'export PYTHONPATH="{py_path}${{PYTHONPATH:+:$PYTHONPATH}}"\n'
        f'exec "{py_exe}" -u -c \'from lupa.luajit21 import LuaRuntime; '
        'r = LuaRuntime(unpack_returned_tuples=True); '
        'r.execute(open("tools/uci_engine.lua").read())\'\n'
    )
    if not wrapper.exists() or wrapper.read_text(encoding="utf-8") != body:
        wrapper.write_text(body, encoding="utf-8")
        wrapper.chmod(0o755)
    return str(wrapper)


def build_rblx_fastchess_args(
    name: str,
    repo_dir: Path = ROOT,
    preset: str = "strong",
    limit_by_preset: bool = False,
    use_book: bool = False,
    eval_file: Optional[str] = None,
    weights: Optional[str] = None,
    movetime_ms: int = 200,
) -> List[str]:
    lua_bin = find_lua_binary()
    parts: List[str] = ["-engine"]
    if lua_bin:
        parts.extend([f"cmd={lua_bin}", "args=tools/uci_engine.lua"])
    else:
        parts.append(f"cmd={_ensure_lupa_uci_wrapper()}")
    parts.extend([
        f"dir={repo_dir}",
        f"name={name}",
        f"st={max(0.05, movetime_ms / 1000.0):.3f}",
        f"option.Preset={preset}",
        f"option.LimitByPreset={'true' if limit_by_preset else 'false'}",
        f"option.OwnBook={'true' if use_book else 'false'}",
    ])
    if weights:
        parts.append(f"option.Weights={weights}")
    if eval_file:
        parts.append(f"option.EvalFile={eval_file}")
    return parts


def build_stockfish_fastchess_args(
    sf_path: str,
    sf_elo: int,
    sf_nodes: Optional[int] = None,
    sf_movetime_ms: int = 100,
) -> List[str]:
    opp_name = "Stockfish-Skill0" if sf_nodes is not None else f"Stockfish-{sf_elo}"
    parts: List[str] = [
        "-engine",
        f"cmd={sf_path}",
        f"name={opp_name}",
        "option.Threads=1",
        "option.Hash=32",
    ]
    if sf_nodes is not None:
        parts.extend([
            "option.UCI_LimitStrength=false",
            "option.Skill Level=0",
            f"nodes={sf_nodes}",
            f"st={max(0.15, sf_movetime_ms / 1000.0):.3f}",
        ])
    elif sf_elo >= 1320:
        parts.extend([
            "option.UCI_LimitStrength=true",
            f"option.UCI_Elo={sf_elo}",
            f"st={max(0.05, sf_movetime_ms / 1000.0):.3f}",
        ])
    else:
        skill = max(0, min(20, int((sf_elo - 800) / 100)))
        parts.extend([
            "option.UCI_LimitStrength=false",
            f"option.Skill Level={skill}",
            f"st={max(0.05, sf_movetime_ms / 1000.0):.3f}",
        ])
    return parts


def _logistic_elo(wins: int, draws: int, losses: int) -> Tuple[float, float, float]:
    total = wins + draws + losses
    score = (wins + 0.5 * draws) / max(1, total)
    clamped = max(0.01, min(0.99, score))
    elo = -400.0 * math.log10(1.0 / clamped - 1.0)
    var = (
        wins * (1.0 - score) ** 2
        + draws * (0.5 - score) ** 2
        + losses * (0.0 - score) ** 2
    ) / max(1, total)
    se = (math.sqrt(var / max(1, total)) * 400.0 / math.log(10.0)) / max(0.05, clamped * (1.0 - clamped))
    return elo, se * 1.96, score


def _compute_llr(wins: int, draws: int, losses: int, elo0: float = 0.0, elo1: float = 20.0) -> float:
    n = wins + draws + losses
    if n <= 0:
        return 0.0
    p0 = 1.0 / (1.0 + 10.0 ** (-elo0 / 400.0))
    p1 = 1.0 / (1.0 + 10.0 ** (-elo1 / 400.0))
    s_tot = wins + 0.5 * draws
    return s_tot * math.log(p1 / p0) + (n - s_tot) * math.log((1.0 - p1) / (1.0 - p0))


def parse_fastchess_output(output: str) -> Dict[str, object]:
    m_games = re.search(
        r"Games:\s*(\d+),\s*Wins:\s*(\d+),\s*Losses:\s*(\d+),\s*Draws:\s*(\d+),\s*Points:\s*([\d.]+)\s*\(([\d.]+)\s*%\)",
        output,
    )
    if not m_games:
        raise RuntimeError(f"Could not parse fastchess results from output:\n{output[-1500:]}")
    games = int(m_games.group(1))
    wins = int(m_games.group(2))
    losses = int(m_games.group(3))
    draws = int(m_games.group(4))
    score = (wins + 0.5 * draws) / max(1, games)

    fb_elo, fb_ci, _ = _logistic_elo(wins, draws, losses)
    elo_val = fb_elo
    ci_val = fb_ci
    elo_raw = "n/a"

    m_elo = re.search(r"^Elo:\s*([^\s,]+)\s*\+/-\s*([^\s,]+)", output, re.MULTILINE)
    if m_elo:
        elo_raw = f"{m_elo.group(1)} +/- {m_elo.group(2)}"
        try:
            e_num = float(m_elo.group(1))
            c_num = float(m_elo.group(2))
            if math.isfinite(e_num):
                elo_val = e_num
            if math.isfinite(c_num):
                ci_val = c_num
        except ValueError:
            pass

    los = None
    m_los = re.search(r"LOS:\s*([\d.]+)\s*%", output)
    if m_los:
        los = float(m_los.group(1))

    ptnml = None
    m_ptn = re.search(r"Ptnml\(0-2\):\s*(\[[^\]]+\])", output)
    if m_ptn:
        ptnml = m_ptn.group(1)

    llr = _compute_llr(wins, draws, losses)
    m_llr = re.search(r"LLR:\s*([-+]?\d+(?:\.\d+)?)", output)
    if m_llr:
        llr = float(m_llr.group(1))

    return {
        "runner": "fastchess",
        "games": games,
        "wins": wins,
        "draws": draws,
        "losses": losses,
        "score": round(score, 4),
        "winRate": round(score, 4),
        "elo": round(elo_val, 1),
        "elo_diff": round(elo_val, 1),
        "ci95": round(ci_val, 1),
        "elo_raw": elo_raw,
        "los": los,
        "ptnml": ptnml,
        "llr": round(llr, 2),
        "raw_output": output,
    }


def run_fastchess_match(
    fastchess_path: str,
    engine_a_args: List[str],
    engine_b_args: List[str],
    games: int = 10,
    openings_file: Path = DEFAULT_OPENINGS_EPD,
    opening_order: str = "random",
    seed: Optional[int] = None,
    concurrency: int = 2,
    sprt: Optional[Tuple[float, float]] = None,
    timemargin_ms: int = 600,
) -> Dict[str, object]:
    if not openings_file.exists():
        raise FileNotFoundError(f"Opening book EPD not found: {openings_file}")
    rounds = max(1, (games + 1) // 2)
    srand_val = max(1, int(seed if seed is not None else int(time.time())))
    conc = max(1, min(int(concurrency), rounds * 2))
    cfg_path = Path(tempfile.gettempdir()) / f"fastchess_cfg_{os.getpid()}_{srand_val}.json"

    cmd: List[str] = [
        fastchess_path,
        *engine_a_args,
        *engine_b_args,
        "-each",
        f"timemargin={timemargin_ms}",
        "-openings",
        f"file={openings_file}",
        "format=epd",
        f"order={opening_order}",
        "-srand",
        str(srand_val),
        "-rounds",
        str(rounds),
        "-repeat",
        "-concurrency",
        str(conc),
        "-resign",
        "movecount=4",
        "score=650",
        "twosided=true",
        "-draw",
        "movenumber=40",
        "movecount=8",
        "score=20",
        "-maxmoves",
        "100",
        "-config",
        f"outname={cfg_path}",
        "stats=false",
        "-output",
        "format=fastchess",
    ]
    if sprt is not None:
        cmd.extend([
            "-sprt",
            f"elo0={sprt[0]}",
            f"elo1={sprt[1]}",
            "alpha=0.05",
            "beta=0.05",
        ])

    try:
        proc = subprocess.run(
            cmd,
            cwd=str(ROOT),
            text=True,
            capture_output=True,
            check=False,
        )
    finally:
        cfg_path.unlink(missing_ok=True)
    combined = (proc.stdout or "") + "\n" + (proc.stderr or "")
    if proc.returncode != 0:
        raise RuntimeError(f"fastchess exited {proc.returncode}:\n{combined[-2000:]}")
    return parse_fastchess_output(combined)


def play_uci_match(
    sf_path: str,
    games: int,
    sf_elo: int,
    movetime_ms: int,
    eval_file: Optional[str] = None,
    preset: str = "strong",
    limit_by_preset: bool = False,
    use_book: bool = False,
    sf_nodes: Optional[int] = None,
    sf_movetime_ms: Optional[int] = None,
) -> Dict[str, object]:
    rblx = spawn_chess_rblx()
    sf = UCIEngine([sf_path])

    rblx.setoption("Preset", preset)
    rblx.setoption("LimitByPreset", "true" if limit_by_preset else "false")
    rblx.setoption("UseBook", "true" if use_book else "false")
    if eval_file:
        rblx.setoption("EvalFile", eval_file)
    rblx.isready()

    sf.setoption("Threads", 1)
    sf.setoption("Hash", 32)
    if sf_elo >= 1320 and sf_nodes is None:
        sf.setoption("UCI_LimitStrength", "true")
        sf.setoption("UCI_Elo", sf_elo)
    else:
        sf.setoption("UCI_LimitStrength", "false")
        sf.setoption("Skill Level", max(0, min(20, int((sf_elo - 800) / 100))))
    sf.isready()

    wins = 0
    draws = 0
    losses = 0
    pairs = max(1, games // 2)
    sf_ms = sf_movetime_ms or movetime_ms

    try:
        for pair_idx in range(pairs):
            opening = list(OPENINGS_POOL[pair_idx % len(OPENINGS_POOL)])
            for rblx_is_white in (True, False):
                rblx.ucinewgame()
                sf.ucinewgame()
                moves = list(opening)
                result = 0.5
                high_cp_streak = 0
                low_cp_streak = 0

                for ply in range(100):
                    side_is_white = (len(moves) % 2) == 0
                    rblx_turn = side_is_white == rblx_is_white
                    mover = rblx if rblx_turn else sf

                    if not rblx_turn and sf_nodes is not None:
                        best, cp, mate = mover.go(moves=moves, nodes=sf_nodes)
                    else:
                        best, cp, mate = mover.go(moves=moves, movetime_ms=(movetime_ms if rblx_turn else sf_ms))
                    if best in ("0000", "(none)", "nil"):
                        # Side to move has no legal move: checkmate or stalemate.
                        if mate == 0 or (cp is not None and abs(cp) > 10000):
                            result = 0.0 if rblx_turn else 1.0
                        else:
                            result = 0.5
                        break

                    moves.append(best)
                    if mate == 1:
                        result = 1.0 if rblx_turn else 0.0
                        break
                    if not rblx_turn and cp is not None:
                        rblx_cp = -cp
                        if rblx_cp >= 650:
                            high_cp_streak += 1
                            low_cp_streak = 0
                        elif rblx_cp <= -650:
                            low_cp_streak += 1
                            high_cp_streak = 0
                        else:
                            high_cp_streak = 0
                            low_cp_streak = 0
                        if high_cp_streak >= 4:
                            result = 1.0
                            break
                        if low_cp_streak >= 4:
                            result = 0.0
                            break
                    if not rblx_turn and mate is not None and mate == 1:
                        result = 0.0
                        break
                    if rblx_turn and mate is not None and mate == 1:
                        result = 1.0
                        break

                if result == 1.0:
                    wins += 1
                elif result == 0.0:
                    losses += 1
                else:
                    draws += 1
    finally:
        rblx.close()
        sf.close()

    total = wins + draws + losses
    score = (wins + 0.5 * draws) / max(1, total)
    clamped = max(0.01, min(0.99, score))
    elo_diff = -400.0 * math.log10(1.0 / clamped - 1.0)
    return {
        "games": total,
        "wins": wins,
        "draws": draws,
        "losses": losses,
        "score": round(score, 4),
        "sf_elo": sf_elo,
        "estimated_elo": round(sf_elo + elo_diff, 1),
        "elo_diff": round(elo_diff, 1),
    }


def generate_and_label_positions(
    sf_path: str,
    target_count: int,
    sf_depth: int,
    dataset_path: Path,
    seed: int = 42,
    grow_positions: int = 0,
    max_positions: int = 60000,
) -> List[Tuple[str, int]]:
    existing: Dict[str, int] = {}
    if dataset_path.exists():
        with dataset_path.open("r", encoding="utf-8") as fh:
            for line in fh:
                line = line.strip()
                if not line:
                    continue
                rec = json.loads(line)
                existing[rec["fen"]] = int(rec["cp"])

    if grow_positions > 0 and len(existing) > 0:
        goal = min(max_positions, max(target_count, len(existing) + grow_positions))
    else:
        goal = min(max_positions, target_count)

    if len(existing) >= goal:
        print(f"Dataset ready from cache: {len(existing)} labeled quiet positions (using {goal})")
        return list(existing.items())[:goal]

    rng = random.Random(seed)
    sf = UCIEngine([sf_path])
    sf.setoption("Threads", 2)
    sf.setoption("Hash", 64)
    sf.setoption("UCI_LimitStrength", "false")
    sf.isready()

    fen_extractor_lua = (
        'package.path = "./?.lua;./?/init.lua;" .. package.path; '
        'local E = require("src.core.engine"); '
        'while true do '
        '  local line = io.read("*l"); if not line then break end; '
        '  local p = E.initialPosition(); '
        '  for u in line:gmatch("%S+") do '
        '    local m = E.matchUCI(p, u); if not m then break end; '
        '    E.applyMove(p, m); '
        '  end; '
        '  local st = E.gameStatus(p); '
        '  local mvs = E.legalMoves(p); '
        '  local quiet = (st == "ongoing") and (#mvs > 0); '
        '  local ucis, quiets = {}, {}; '
        '  for i = 1, #mvs do '
        '    local m = mvs[i]; '
        '    local u = E.toUCI(m); '
        '    ucis[i] = u; '
        '    if m.cap == 0 and m.promo == 0 then quiets[#quiets + 1] = u end; '
        '  end; '
        '  io.write(E.toFEN(p) .. "\\t" .. (quiet and "1" or "0") .. "\\t" .. table.concat(ucis, " ") .. "\\t" .. table.concat(quiets, " ") .. "\\n"); '
        '  io.flush(); '
        'end'
    )

    env = os.environ.copy()
    if not find_lua_binary() and Path("/tmp/luarunner").exists():
        env["PYTHONPATH"] = "/tmp/luarunner" + (":" + env["PYTHONPATH"] if env.get("PYTHONPATH") else "")

    with tempfile.NamedTemporaryFile("w", suffix=".lua", delete=False) as tf:
        tf.write(fen_extractor_lua)
        helper_path = tf.name

    board_proc = subprocess.Popen(
        lua_cmd(helper_path, []),
        cwd=str(ROOT),
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        text=True,
        bufsize=1,
        env=env,
    )

    def inspect_line(moves: List[str]) -> Tuple[str, bool, List[str], set]:
        assert board_proc.stdin is not None and board_proc.stdout is not None
        board_proc.stdin.write(" ".join(moves) + "\n")
        board_proc.stdin.flush()
        resp = board_proc.stdout.readline().rstrip("\n")
        parts = resp.split("\t")
        fen = parts[0]
        quiet = parts[1] == "1"
        legal = parts[2].split() if len(parts) > 2 and parts[2] else []
        quiet_set = set(parts[3].split()) if len(parts) > 3 and parts[3] else set()
        return fen, quiet, legal, quiet_set

    dataset_path.parent.mkdir(parents=True, exist_ok=True)
    added = 0
    try:
        with dataset_path.open("a", encoding="utf-8") as out_f:
            sf.ucinewgame()
            while len(existing) < goal:
                moves = list(rng.choice(OPENINGS_POOL))
                # Play 2..7 randomized legal moves for diverse middlegame/endgame branches
                for _ in range(rng.randint(2, 7)):
                    _, _, legal, _ = inspect_line(moves)
                    if not legal:
                        break
                    moves.append(rng.choice(legal))

                for ply in range(60):
                    fen, quiet, legal, quiet_set = inspect_line(moves)
                    if not legal:
                        break
                    # Sample every few plies when not in check
                    if quiet and (ply % 2 == 0 or rng.random() < 0.35) and fen not in existing:
                        best, cp, mate = sf.go(fen=fen, depth=sf_depth)
                        if best in ("0000", "(none)"):
                            break
                        # Exact quiet-position filter: skip positions whose Stockfish best move is a capture or promotion
                        is_tactical = best not in quiet_set
                        if mate is not None:
                            white_cp = (1400 if mate > 0 else -1400) * (1 if (len(moves) % 2 == 0) else -1)
                        elif cp is not None:
                            white_cp = cp * (1 if (len(moves) % 2 == 0) else -1)
                            white_cp = max(-1500, min(1500, white_cp))
                        else:
                            white_cp = 0

                        if not is_tactical and abs(white_cp) < 1200:
                            existing[fen] = white_cp
                            out_f.write(json.dumps({"fen": fen, "cp": white_cp}) + "\n")
                            added += 1
                            if len(existing) >= goal:
                                break

                    # Advance game with mixture of Stockfish move & occasional suboptimal move for diverse imbalance
                    if rng.random() < 0.80:
                        best, _, _ = sf.go(fen=fen, depth=max(2, sf_depth // 3))
                        if best in ("0000", "(none)"):
                            break
                        moves.append(best)
                    else:
                        moves.append(rng.choice(legal))
    finally:
        sf.close()
        board_proc.kill()
        Path(helper_path).unlink(missing_ok=True)

    print(f"Dataset ready: {len(existing)} labeled quiet positions ({added} newly generated, seed={seed})")
    return list(existing.items())[:goal]


def sigmoid(x: float) -> float:
    if x >= 35.0:
        return 1.0
    if x <= -35.0:
        return 0.0
    return 1.0 / (1.0 + math.exp(-x))


def train_texel_adam(
    samples: List[Tuple[int, Dict[int, float]]],
    baseline_vec: List[float],
    epochs: int = 250,
    lr: float = 0.35,
    l2_prior: float = 4e-4,
    k_scale: float = 400.0,
) -> Tuple[List[float], float, float]:
    dim = len(baseline_vec)
    rng = random.Random(1234)
    data = list(samples)
    rng.shuffle(data)
    split = max(1, int(len(data) * 0.9))
    train_data = data[:split]
    val_data = data[split:] or train_data

    scale_k = math.log(10.0) / k_scale  # sigmoid(cp * scale_k) == 1 / (1 + 10^(-cp/400))

    def eval_loss(subset: List[Tuple[int, Dict[int, float]]], weights: List[float]) -> float:
        tot = 0.0
        for cp, feat in subset:
            t = sigmoid(cp * scale_k)
            pred_cp = 0.0
            for idx, val in feat.items():
                pred_cp += val * weights[idx - 1]
            p = sigmoid(pred_cp * scale_k)
            eps = 1e-7
            tot -= t * math.log(max(eps, p)) + (1.0 - t) * math.log(max(eps, 1.0 - p))
        return tot / max(1, len(subset))

    def regularize_vec(w_vec) -> None:
        # Enforce material & positional sanity bounds + left-right file symmetry on non-king PSTs
        w_vec[0] = max(85.0, min(115.0, float(w_vec[0])))
        bounds = [(270.0, 380.0), (285.0, 400.0), (450.0, 580.0), (820.0, 1050.0)]
        for i, (lo, hi) in enumerate(bounds, start=1):
            w_vec[i] = max(lo, min(hi, float(w_vec[i])))
        # Left-right file symmetry on PST_PAWN..PST_QUEEN (indices 5..324)
        for tbl in range(5):
            base = 5 + tbl * 64
            for row in range(8):
                for col in range(4):
                    a = base + row * 8 + col
                    b = base + row * 8 + (7 - col)
                    avg = 0.5 * (float(w_vec[a]) + float(w_vec[b]))
                    w_vec[a] = avg
                    w_vec[b] = avg
        # Unused pawn promotion/start ranks (rank 8 = 5..12, rank 1 = 61..68)
        for col in range(8):
            w_vec[5 + col] = 0.0
            w_vec[5 + 56 + col] = 0.0
        # Passed pawn monotonicity (indices 453..460: rank 1..8)
        w_vec[453] = 0.0
        w_vec[460] = 0.0
        prev_pp = 0.0
        for r in range(454, 460):
            val = max(prev_pp, min(220.0, float(w_vec[r])))
            w_vec[r] = val
            prev_pp = val
        # Positive structural bonuses & penalties
        scalar_bounds = {
            461: (5.0, 60.0),   # doubledPawn
            462: (5.0, 60.0),   # isolatedPawn
            463: (10.0, 80.0),  # bishopPair
            464: (5.0, 65.0),   # rookOpenFile
            465: (0.0, 45.0),   # rookSemiOpen
            466: (5.0, 65.0),   # rookSeventh
            467: (0.0, 60.0),   # knightOutpost
            468: (0.0, 50.0),   # kingShield
            469: (0.0, 20.0),   # mobilityKnight
            470: (0.0, 20.0),   # mobilityBishop
            471: (0.0, 15.0),   # mobilityRook
            472: (0.0, 12.0),   # mobilityQueen
            473: (0.0, 45.0),   # devPenalty
            474: (0.0, 30.0),   # tempo
        }
        for idx, (lo, hi) in scalar_bounds.items():
            if idx < len(w_vec):
                w_vec[idx] = max(lo, min(hi, float(w_vec[idx])))

    try:
        import numpy as np  # type: ignore

        w = np.array(baseline_vec, dtype=np.float64)
        w0 = np.array(baseline_vec, dtype=np.float64)
        m = np.zeros(dim, dtype=np.float64)
        v = np.zeros(dim, dtype=np.float64)

        n_tr = len(train_data)
        y_tr = np.array([sigmoid(cp * scale_k) for cp, _ in train_data], dtype=np.float64)
        X_tr = np.zeros((n_tr, dim), dtype=np.float64)
        for row_i, (_, feat) in enumerate(train_data):
            for idx, val in feat.items():
                X_tr[row_i, idx - 1] = val

        n_val = len(val_data)
        y_val = np.array([sigmoid(cp * scale_k) for cp, _ in val_data], dtype=np.float64)
        X_val = np.zeros((n_val, dim), dtype=np.float64)
        for row_i, (_, feat) in enumerate(val_data):
            for idx, val in feat.items():
                X_val[row_i, idx - 1] = val

        def np_loss(X, y, w_vec):
            logits = np.clip((X @ w_vec) * scale_k, -30.0, 30.0)
            p = 1.0 / (1.0 + np.exp(-logits))
            eps = 1e-7
            return float(-np.mean(y * np.log(np.maximum(eps, p)) + (1.0 - y) * np.log(np.maximum(eps, 1.0 - p))))

        init_val_loss = np_loss(X_val, y_val, w0)
        best_val = init_val_loss
        best_w = w0.copy()
        beta1, beta2, eps = 0.9, 0.999, 1e-8

        anchor = np.full(dim, l2_prior, dtype=np.float64)
        anchor[0] = 0.05

        for ep in range(1, epochs + 1):
            step_lr = lr * (0.4 + 0.6 * 0.5 * (1.0 + math.cos(math.pi * ep / max(1, epochs))))
            logits = np.clip((X_tr @ w) * scale_k, -30.0, 30.0)
            p = 1.0 / (1.0 + np.exp(-logits))
            grad = (X_tr.T @ (p - y_tr)) * (scale_k / n_tr) + anchor * (w - w0)
            m = beta1 * m + (1.0 - beta1) * grad
            v = beta2 * v + (1.0 - beta2) * (grad * grad)
            m_hat = m / (1.0 - beta1 ** ep)
            v_hat = v / (1.0 - beta2 ** ep)
            w -= step_lr * m_hat / (np.sqrt(v_hat) + eps)
            regularize_vec(w)

            if ep % 10 == 0 or ep == epochs:
                vl = np_loss(X_val, y_val, w)
                if vl < best_val:
                    best_val = vl
                    best_w = w.copy()
                if ep % 50 == 0 or ep == epochs:
                    print(f"Epoch {ep:3d}/{epochs} | val_loss={vl:.6f} (init={init_val_loss:.6f})")

        final_vec = [int(round(float(x))) for x in best_w]
        return final_vec, init_val_loss, best_val

    except ImportError:
        w = list(baseline_vec)
        m = [0.0] * dim
        v = [0.0] * dim
        init_val_loss = eval_loss(val_data, w)
        best_val = init_val_loss
        best_w = list(w)
        beta1, beta2, eps = 0.9, 0.999, 1e-8
        n_tr = max(1, len(train_data))

        for ep in range(1, epochs + 1):
            step_lr = lr * (0.4 + 0.6 * 0.5 * (1.0 + math.cos(math.pi * ep / max(1, epochs))))
            grad = [l2_prior * (w[j] - baseline_vec[j]) for j in range(dim)]
            grad[0] += 0.05 * (w[0] - baseline_vec[0])
            for cp, feat in train_data:
                t = sigmoid(cp * scale_k)
                pred = 0.0
                for idx, val in feat.items():
                    pred += val * w[idx - 1]
                p = sigmoid(pred * scale_k)
                err = (p - t) * (scale_k / n_tr)
                for idx, val in feat.items():
                    grad[idx - 1] += err * val

            b1_corr = 1.0 - beta1 ** ep
            b2_corr = 1.0 - beta2 ** ep
            for j in range(dim):
                m[j] = beta1 * m[j] + (1.0 - beta1) * grad[j]
                v[j] = beta2 * v[j] + (1.0 - beta2) * grad[j] * grad[j]
                w[j] -= step_lr * (m[j] / b1_corr) / (math.sqrt(v[j] / b2_corr) + eps)

            regularize_vec(w)
            vl = eval_loss(val_data, w)
            if vl < best_val:
                best_val = vl
                best_w = list(w)

        return [int(round(x)) for x in best_w], init_val_loss, best_val


def play_fastchess_vs_stockfish(
    fastchess_path: str,
    sf_path: str,
    games: int,
    sf_elo: int,
    movetime_ms: int,
    eval_file: Optional[str] = None,
    preset: str = "strong",
    limit_by_preset: bool = False,
    use_book: bool = False,
    sf_nodes: Optional[int] = None,
    sf_movetime_ms: Optional[int] = None,
    openings_file: Path = DEFAULT_OPENINGS_EPD,
    opening_order: str = "random",
    seed: Optional[int] = None,
    concurrency: int = 2,
) -> Dict[str, object]:
    eng_a = build_rblx_fastchess_args(
        name=f"chess-rblx-{preset}",
        repo_dir=ROOT,
        preset=preset,
        limit_by_preset=limit_by_preset,
        use_book=use_book,
        eval_file=eval_file,
        movetime_ms=movetime_ms,
    )
    eng_b = build_stockfish_fastchess_args(
        sf_path=sf_path,
        sf_elo=sf_elo,
        sf_nodes=sf_nodes,
        sf_movetime_ms=sf_movetime_ms or movetime_ms,
    )
    res = run_fastchess_match(
        fastchess_path,
        eng_a,
        eng_b,
        games=games,
        openings_file=openings_file,
        opening_order=opening_order,
        seed=seed,
        concurrency=concurrency,
    )
    res["sf_elo"] = sf_elo
    res["estimated_elo"] = round(sf_elo + float(res["elo_diff"]), 1)
    return res


def run_smoke_test() -> None:
    print("=== 1. Testing UCI Engine Protocol ===")
    uci = spawn_chess_rblx()
    try:
        uci.setoption("Preset", "beginner")
        uci.isready()
        best, cp, mate = uci.go(moves=["e2e4", "e7e5"], depth=2)
        assert best != "0000" and len(best) >= 4, f"Unexpected UCI bestmove: {best}"
        print(f"[PASS] UCI go startpos->e4 e5 returned bestmove={best} cp={cp} mate={mate}")
    finally:
        uci.close()

    print("=== 2. Testing Feature Extraction Alignment ===")
    base_raw = run_lua("tools/eval_features.lua", ["--dump-baseline"])
    base = json.loads(base_raw)
    dim = int(base["dim"])
    vec = [float(x) for x in base["vec"]]
    assert dim == 475, f"Expected 475 features, got {dim}"

    sample_fens = [
        ("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1", 15),
        ("r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1", 110),
        ("4k3/8/3P4/8/8/8/8/4K3 w - - 0 1", 320),
        ("r1bq1rk1/pppp1ppp/2n2n2/2b1p3/2B1P3/2NP1N2/PPP2PPP/R1BQ1RK1 w - - 0 6", 35),
    ]
    stdin_payload = "\n".join(f"{fen}\t{cp}" for fen, cp in sample_fens) + "\n"
    ext_raw = run_lua("tools/eval_features.lua", ["--extract"], stdin_text=stdin_payload)
    parsed_samples: List[Tuple[int, Dict[int, float]]] = []
    for line in ext_raw.strip().splitlines():
        cp_s, feat_s = line.split("\t")
        fmap: Dict[int, float] = {}
        for pair in feat_s.split(","):
            if pair:
                i_s, v_s = pair.split(":")
                fmap[int(i_s)] = float(v_s)
        parsed_samples.append((int(cp_s), fmap))
    assert len(parsed_samples) == len(sample_fens)
    print(f"[PASS] Extracted {dim}-dim exact sparse features for {len(parsed_samples)} positions")

    print("=== 3. Testing Texel Adam Loop & Tactical Arena ===")
    tuned_vec, loss0, loss1 = train_texel_adam(parsed_samples, vec, epochs=15, lr=0.4)
    assert len(tuned_vec) == dim and loss1 <= loss0 + 1e-6
    print(f"[PASS] Texel Adam loop converged: loss {loss0:.5f} -> {loss1:.5f}")

    tac_raw = run_lua("tools/arena.lua", ["--tactical", "--depth", "4", "--time", "0.6", "--json"])
    tac = json.loads(tac_raw)
    assert tac["solved"] >= 13, f"Tactical solve rate too low: {tac}"
    print(f"[PASS] Tactical Arena: {tac['solved']}/{tac['total']} solved @ {tac['nps']} NPS")


def calibrate_presets(
    sf_path: str,
    games: int = 6,
    movetime_ms: int = 800,
    fastchess_path: Optional[str] = None,
    openings_file: Path = DEFAULT_OPENINGS_EPD,
    seed: int = 42,
    concurrency: int = 2,
) -> Tuple[str, Dict[str, object]]:
    # 1. Internal ladder across Engine.PRESETS (beginner -> casual -> intermediate -> strong -> expert)
    ladder_cap_ms = min(1400, max(850, int(movetime_ms * 1.4)))
    preset_pairs = [
        ("casual", "beginner"),
        ("intermediate", "casual"),
        ("strong", "intermediate"),
        ("expert", "strong"),
    ]
    ladder: List[Dict[str, object]] = []
    if fastchess_path:
        for idx, (hi, lo) in enumerate(preset_pairs):
            eng_hi = build_rblx_fastchess_args(
                name=f"chess-rblx-{hi}",
                preset=hi,
                limit_by_preset=True,
                movetime_ms=ladder_cap_ms,
            )
            eng_lo = build_rblx_fastchess_args(
                name=f"chess-rblx-{lo}",
                preset=lo,
                limit_by_preset=True,
                movetime_ms=ladder_cap_ms,
            )
            res = run_fastchess_match(
                fastchess_path,
                eng_hi,
                eng_lo,
                games=max(4, min(games, 6)),
                openings_file=openings_file,
                opening_order="random",
                seed=seed + 100 + idx,
                concurrency=concurrency,
            )
            ladder.append({
                "higher": hi,
                "lower": lo,
                "games": res["games"],
                "wins": res["wins"],
                "draws": res["draws"],
                "losses": res["losses"],
                "winRate": res["winRate"],
                "eloDiff": res["elo_diff"],
                "ci95": res["ci95"],
                "ptnml": res.get("ptnml"),
            })
    else:
        ladder_raw = run_lua(
            "tools/arena.lua",
            [
                "--presets",
                "--games",
                str(max(4, min(games, 6))),
                "--time",
                str(ladder_cap_ms / 1000.0),
                "--seed",
                str(seed),
                "--json",
            ],
        )
        ladder = json.loads(ladder_raw).get("rungs", [])

    # 2. Direct Stockfish calibration per preset (LimitByPreset = true so each tier obeys depth/time/noise)
    tiers = [
        ("beginner",     1000, 200,  min(movetime_ms, 350)),
        ("casual",       1320, None, min(movetime_ms, 500)),
        ("intermediate", 1600, None, min(movetime_ms, 700)),
        ("strong",       1800, None, min(int(movetime_ms * 1.2), 1000)),
        ("expert",       2000, None, min(int(movetime_ms * 1.6), 1400)),
    ]

    sf_rows = []
    if fastchess_path:
        for idx, (preset_id, sf_elo, sf_nodes, tier_ms) in enumerate(tiers):
            res = play_fastchess_vs_stockfish(
                fastchess_path,
                sf_path,
                games=max(4, games),
                sf_elo=sf_elo,
                movetime_ms=tier_ms,
                preset=preset_id,
                limit_by_preset=True,
                sf_nodes=sf_nodes,
                sf_movetime_ms=90,
                openings_file=openings_file,
                opening_order="random",
                seed=seed + idx,
                concurrency=concurrency,
            )
            opp_label = "SF Skill 0 (200n)" if sf_nodes else f"SF UCI_Elo {sf_elo}"
            sf_rows.append((preset_id, opp_label, res))
    else:
        def run_tier(item):
            preset_id, sf_elo, sf_nodes, tier_ms = item
            res = play_uci_match(
                sf_path,
                games=max(4, games),
                sf_elo=sf_elo,
                movetime_ms=tier_ms,
                preset=preset_id,
                limit_by_preset=True,
                sf_nodes=sf_nodes,
                sf_movetime_ms=90,
            )
            opp_label = "SF Skill 0 (200n)" if sf_nodes else f"SF UCI_Elo {sf_elo}"
            return (preset_id, opp_label, res)

        with concurrent.futures.ThreadPoolExecutor(max_workers=3) as pool:
            sf_rows = list(pool.map(run_tier, tiers))

    runner_label = f"`fastchess` (`-openings file={openings_file.name} format=epd order=random -repeat`, seed `{seed}`, concurrency `{concurrency}`)" if fastchess_path else "`play_uci_match` fallback"
    lines = [
        "### Per-Preset Bot Calibration Report",
        f"- **Match Runner & Book:** {runner_label}",
        "",
        "| Preset | Opponent | Score (`+W/=D/-L`) | Win % | Est. Elo |",
        "| :--- | :--- | :--- | ---: | ---: |",
    ]
    for preset_id, opp_label, res in sf_rows:
        elo_note = (
            f"~{res['estimated_elo']}"
            if 0.0 < float(res["score"]) < 1.0
            else (f"> {res['sf_elo']}" if float(res["score"]) == 1.0 else f"< {res['sf_elo']}")
        )
        lines.append(
            f"| `{preset_id}` | {opp_label} | `+{res['wins']} / ={res['draws']} / -{res['losses']}` | {float(res['score'])*100:.1f}% | **{elo_note}** |"
        )

    lines.extend([
        "",
        "| Internal Self-Play Ladder | Score (`+W/=D/-L`) | Win % | Gap (`ΔElo`) |",
        "| :--- | :--- | ---: | ---: |",
    ])
    for rung in ladder:
        ptn = f" (Ptnml `{rung['ptnml']}`)" if rung.get("ptnml") else ""
        lines.append(
            f"| `{rung['higher']}` vs `{rung['lower']}` | `+{rung['wins']} / ={rung['draws']} / -{rung['losses']}` | {float(rung['winRate'])*100:.1f}% | `{float(rung['eloDiff']):+.1f} +/- {float(rung['ci95']):.1f}`{ptn} |"
        )
    lines.append("")
    return "\n".join(lines), {"ladder": ladder, "stockfish": sf_rows}


def main() -> None:
    parser = argparse.ArgumentParser(description="Stockfish trainer & evaluator for chess-rblx")
    parser.add_argument("--smoke-test", action="store_true", help="Verify pipeline without requiring Stockfish")
    parser.add_argument("--eval-only", action="store_true", help="Run tactical + Stockfish Elo evaluation only")
    parser.add_argument("--calibrate-presets", action="store_true", help="Benchmark all 5 bot presets against Stockfish + ladder")
    parser.add_argument("--compare-dir", type=str, default=None, help="Compare current repo against base checkout dir via fastchess")
    parser.add_argument("--stockfish", type=str, default=None, help="Path to Stockfish binary")
    parser.add_argument("--fastchess", type=str, default=None, help="Path to fastchess binary")
    parser.add_argument("--require-fastchess", action="store_true", help="Fail if fastchess binary or openings.epd is missing")
    parser.add_argument("--openings", type=str, default="tools/openings.epd", help="EPD opening book file for fastchess")
    parser.add_argument("--concurrency", type=int, default=min(4, max(2, os.cpu_count() or 2)), help="Fastchess concurrent games")
    parser.add_argument("--positions", type=int, default=10000, help="Min Stockfish-labeled quiet positions (on cold cache)")
    parser.add_argument("--grow-positions", type=int, default=0, help="Extra fresh positions to append if cache already exists")
    parser.add_argument("--max-positions", type=int, default=60000, help="Maximum total cached positions to keep")
    parser.add_argument("--seed", type=int, default=None, help="RNG seed for training & opening book randomization")
    parser.add_argument("--sf-depth", type=int, default=9, help="Stockfish labeling search depth")
    parser.add_argument("--epochs", type=int, default=250, help="Texel Adam optimization epochs")
    parser.add_argument("--lr", type=float, default=0.35, help="Adam learning rate")
    parser.add_argument("--dataset", type=str, default=".cache/sf_dataset.jsonl", help="Quiet labeled dataset JSONL")
    parser.add_argument("--out", type=str, default=".cache/trained_eval.json", help="Output JSON weights file")
    parser.add_argument("--games", type=int, default=24, help="Games for self-play and Stockfish match")
    parser.add_argument("--sf-elo", type=int, default=1500, help="Target Stockfish UCI_Elo for calibration match")
    parser.add_argument("--movetime-ms", type=int, default=150, help="Move time (ms) during Elo match")
    parser.add_argument("--min-elo", type=float, default=5.0, help="Min self-play Elo gain required before --apply")
    parser.add_argument("--apply", action="store_true", help="Patch src/core/evaluate.lua if Elo improved")
    parser.add_argument("--summary-out", type=str, default=None, help="Write Markdown report to path")
    args = parser.parse_args()

    if args.smoke_test:
        run_smoke_test()
        return

    seed_val = int(args.seed) if args.seed is not None else max(1, int(time.time()))
    openings_path = Path(args.openings)
    if not openings_path.is_absolute():
        openings_path = (ROOT / openings_path).resolve()

    fastchess_path = find_fastchess(args.fastchess)
    if args.require_fastchess and not fastchess_path:
        sys.stderr.write("fastchess binary not found; install fastchess or pass --fastchess /path/to/fastchess\n")
        sys.exit(2)
    if args.require_fastchess and not openings_path.exists():
        sys.stderr.write(f"Opening book EPD not found: {openings_path}\n")
        sys.exit(2)

    if args.compare_dir:
        if not fastchess_path:
            sys.stderr.write("--compare-dir requires fastchess\n")
            sys.exit(2)
        base_dir = Path(args.compare_dir).resolve()
        eng_new = build_rblx_fastchess_args(name="chess-rblx-pr", repo_dir=ROOT, movetime_ms=args.movetime_ms)
        eng_base = build_rblx_fastchess_args(name="chess-rblx-main", repo_dir=base_dir, movetime_ms=args.movetime_ms)
        res = run_fastchess_match(
            fastchess_path,
            eng_new,
            eng_base,
            games=max(4, args.games),
            openings_file=openings_path,
            opening_order="random",
            seed=seed_val,
            concurrency=args.concurrency,
            sprt=(-5.0, 15.0),
        )
        lines = [
            "### Fastchess Self-Play vs `origin/main`",
            f"- **Book:** `{openings_path.name}` (`order=random`, `-repeat`, seed `{seed_val}`)",
            f"- **Score (`+W/=D/-L`):** `+{res['wins']} / ={res['draws']} / -{res['losses']}` ({float(res['score'])*100:.1f}%)",
            f"- **Elo / SPRT:** `{float(res['elo']):+.1f} +/- {float(res['ci95']):.1f}` (Fastchess `{res['elo_raw']}` | LOS `{res['los']}%` | LLR `{res['llr']}` | Ptnml `{res['ptnml']}`)",
            "",
        ]
        txt = "\n".join(lines)
        print(txt)
        if args.summary_out:
            Path(args.summary_out).write_text(txt, encoding="utf-8")
        return

    sf_path = find_stockfish(args.stockfish)
    if not sf_path:
        sys.stderr.write("Stockfish binary not found; install stockfish or pass --stockfish /path/to/stockfish\n")
        sys.exit(2)

    if args.calibrate_presets:
        cal_md, _ = calibrate_presets(
            sf_path,
            games=args.games,
            movetime_ms=max(400, args.movetime_ms),
            fastchess_path=fastchess_path,
            openings_file=openings_path,
            seed=seed_val,
            concurrency=args.concurrency,
        )
        print(cal_md)
        if args.summary_out:
            Path(args.summary_out).write_text(cal_md, encoding="utf-8")
        return

    if args.eval_only:
        tac = json.loads(run_lua("tools/arena.lua", ["--tactical", "--depth", "4", "--time", "0.6", "--json"]))
        if fastchess_path:
            sf_res = play_fastchess_vs_stockfish(
                fastchess_path,
                sf_path,
                games=args.games,
                sf_elo=args.sf_elo,
                movetime_ms=args.movetime_ms,
                openings_file=openings_path,
                opening_order="random",
                seed=seed_val,
                concurrency=args.concurrency,
            )
            runner_note = f"`fastchess` (`{openings_path.name}`, `order=random`, seed `{seed_val}`)"
        else:
            sf_res = play_uci_match(sf_path, games=args.games, sf_elo=args.sf_elo, movetime_ms=args.movetime_ms)
            runner_note = "`play_uci_match`"
        report = [
            "### Chess.rblx Engine Benchmark",
            f"- **Match Runner:** {runner_note}",
            f"- **Tactical Suite:** `{tac['solved']}/{tac['total']}` solved (`{tac['nps']}` NPS)",
            f"- **vs Stockfish (UCI_Elo {args.sf_elo}, {sf_res['games']} games):** `+{sf_res['wins']} / ={sf_res['draws']} / -{sf_res['losses']}` ({float(sf_res['score'])*100:.1f}%) → Estimated Elo **{sf_res['estimated_elo']}**",
        ]
        txt = "\n".join(report) + "\n"
        print(txt)
        if args.summary_out:
            Path(args.summary_out).write_text(txt, encoding="utf-8")
        return

    dataset_path = (ROOT / args.dataset).resolve()
    out_path = (ROOT / args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)

    print(f"Using Stockfish: {sf_path}")
    items = generate_and_label_positions(
        sf_path,
        args.positions,
        args.sf_depth,
        dataset_path,
        seed=seed_val,
        grow_positions=args.grow_positions,
        max_positions=args.max_positions,
    )

    base = json.loads(run_lua("tools/eval_features.lua", ["--dump-baseline"]))
    baseline_vec = [float(x) for x in base["vec"]]

    stdin_lines = "\n".join(f"{fen}\t{cp}" for fen, cp in items) + "\n"
    ext_raw = run_lua("tools/eval_features.lua", ["--extract"], stdin_text=stdin_lines)
    samples: List[Tuple[int, Dict[int, float]]] = []
    for line in ext_raw.strip().splitlines():
        cp_s, feat_s = line.split("\t")
        fmap: Dict[int, float] = {}
        for pair in feat_s.split(","):
            if pair:
                i_s, v_s = pair.split(":")
                fmap[int(i_s)] = float(v_s)
        samples.append((int(cp_s), fmap))

    trained_vec, loss0, loss1 = train_texel_adam(samples, baseline_vec, epochs=args.epochs, lr=args.lr)
    out_path.write_text(
        json.dumps(
            {
                "id": "balanced",
                "name": "Balanced Standard (Stockfish-Tuned)",
                "dim": len(trained_vec),
                "positions": len(samples),
                "sf_depth": args.sf_depth,
                "loss_init": loss0,
                "loss_final": loss1,
                "vec": trained_vec,
            },
            indent=2,
        )
        + "\n",
        encoding="utf-8",
    )
    print(f"Saved trained weights -> {out_path}")

    tac_base = json.loads(run_lua("tools/arena.lua", ["--tactical", "--depth", "4", "--time", "0.6", "--json"]))
    tac_new = json.loads(
        run_lua("tools/arena.lua", ["--tactical", "--depth", "4", "--time", "0.6", "--weightsA", str(out_path), "--json"])
    )

    if fastchess_path:
        eng_new = build_rblx_fastchess_args(
            name="trained-eval",
            eval_file=str(out_path),
            movetime_ms=max(120, args.movetime_ms),
        )
        eng_base = build_rblx_fastchess_args(
            name="main-eval",
            eval_file="default",
            movetime_ms=max(120, args.movetime_ms),
        )
        match_res = run_fastchess_match(
            fastchess_path,
            eng_new,
            eng_base,
            games=max(12, args.games),
            openings_file=openings_path,
            opening_order="random",
            seed=seed_val + 50,
            concurrency=args.concurrency,
            sprt=(0.0, 20.0),
        )
        sf_res = play_fastchess_vs_stockfish(
            fastchess_path,
            sf_path,
            games=args.games,
            sf_elo=args.sf_elo,
            movetime_ms=args.movetime_ms,
            eval_file=str(out_path),
            openings_file=openings_path,
            opening_order="random",
            seed=seed_val + 75,
            concurrency=args.concurrency,
        )
        gauntlet_runner = f"Fastchess (`{openings_path.name}`, `order=random`, seed `{seed_val}`)"
    else:
        match_res = json.loads(
            run_lua(
                "tools/arena.lua",
                [
                    "--match",
                    "--games",
                    str(max(12, args.games)),
                    "--depth",
                    "4",
                    "--time",
                    "0.15",
                    "--seed",
                    str(seed_val),
                    "--weightsA",
                    str(out_path),
                    "--weightsB",
                    "balanced",
                    "--json",
                ],
            )
        )
        sf_res = play_uci_match(
            sf_path,
            games=args.games,
            sf_elo=args.sf_elo,
            movetime_ms=args.movetime_ms,
            eval_file=str(out_path),
        )
        gauntlet_runner = "Fallback Lua/UCI runner"

    tactics_ok = int(tac_new["solved"]) >= min(int(tac_base["solved"]), int(tac_new["total"]) - 1) and int(tac_new["solved"]) >= int(tac_new["total"]) - 1
    elo_ok = float(match_res["elo"]) >= args.min_elo
    applied = False
    if args.apply and elo_ok and tactics_ok:
        run_lua("tools/eval_features.lua", ["--patch-evaluate", str(out_path)])
        applied = True

    ptn_note = f" | Ptnml `{match_res['ptnml']}`" if match_res.get("ptnml") else ""
    summary = "\n".join(
        [
            "### Stockfish Texel Distillation Training Report",
            f"- **Match Runner & Opening Book:** {gauntlet_runner}",
            f"- **Quiet Positions:** `{len(samples)}` labeled at Stockfish depth `{args.sf_depth}` (seed `{seed_val}`)",
            f"- **Validation BCE Loss:** `{loss0:.6f}` -> `{loss1:.6f}`",
            f"- **Tactical Gate:** `{tac_new['solved']}/{tac_new['total']}` solved (baseline `{tac_base['solved']}/{tac_base['total']}`, `{tac_new['nps']}` NPS)",
            f"- **Self-Play Gauntlet (Trained vs Current `main`):** `+{match_res['wins']} / ={match_res['draws']} / -{match_res['losses']}` ({float(match_res['winRate'])*100:.1f}%) | **Elo `{float(match_res['elo']):+.1f} +/- {float(match_res['ci95']):.1f}`** (LLR `{match_res['llr']:.2f}`{ptn_note})",
            f"- **vs Stockfish (`UCI_Elo {args.sf_elo}`):** `+{sf_res['wins']} / ={sf_res['draws']} / -{sf_res['losses']}` -> Estimated Elo **`{sf_res['estimated_elo']}`**",
            f"- **Applied to `src/core/evaluate.lua`:** `{applied}` (gates: `Elo >= +{args.min_elo}` -> `{elo_ok}`, tactics -> `{tactics_ok}`)",
            "",
        ]
    )
    print(summary)
    if args.summary_out:
        Path(args.summary_out).write_text(summary, encoding="utf-8")


if __name__ == "__main__":
    main()
