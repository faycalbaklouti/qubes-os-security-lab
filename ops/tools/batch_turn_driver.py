#!/usr/bin/env python3
import argparse
import concurrent.futures
import json
import os
import pathlib
import subprocess
import sys
import time
import urllib.error
import urllib.request

DEFAULT_BASE_URL = os.environ.get("ANTHROPIC_BATCH_BASE_URL", "http://localhost:4002")
DEFAULT_MODEL = "claude-sonnet-5-6"
MAX_TOOL_OUTPUT = 24000


def load_api_key(auth_path: str | None = None) -> str:
    env_key = os.environ.get("AI_GATEWAY_KEY") or os.environ.get("ANTHROPIC_API_KEY")
    if env_key:
        return env_key.strip()
    path = pathlib.Path(auth_path or os.path.expanduser("~/.omo/agent/auth.json"))
    data = json.loads(path.read_text())
    return data["ai-gateway"]["key"].strip()


def tool_schemas(read_only: bool) -> list[dict]:
    tools = [
        {
            "name": "read_file",
            "description": "Read a UTF-8 text file with optional 1-indexed offset and line limit.",
            "input_schema": {
                "type": "object",
                "properties": {
                    "path": {"type": "string", "description": "Absolute or cwd-relative file path."},
                    "offset": {"type": "integer", "minimum": 1, "description": "1-indexed starting line (default 1)."},
                    "limit": {"type": "integer", "minimum": 1, "maximum": 400, "description": "Max lines (default 200)."},
                },
                "required": ["path"],
            },
        },
        {
            "name": "grep_files",
            "description": "Search text files under a path with grep -rnE (capped at 120 matches).",
            "input_schema": {
                "type": "object",
                "properties": {
                    "pattern": {"type": "string", "description": "Extended regex pattern."},
                    "path": {"type": "string", "description": "File or directory to search."},
                },
                "required": ["pattern", "path"],
            },
        },
        {
            "name": "list_dir",
            "description": "List entries in a directory (up to 200 entries).",
            "input_schema": {
                "type": "object",
                "properties": {
                    "path": {"type": "string", "description": "Directory path."},
                },
                "required": ["path"],
            },
        },
    ]
    if not read_only:
        tools.extend([
            {
                "name": "write_file",
                "description": "Write a UTF-8 file inside this lane's designated output directory.",
                "input_schema": {
                    "type": "object",
                    "properties": {
                        "path": {"type": "string", "description": "Relative path inside lane out_dir (or absolute inside out_dir)."},
                        "content": {"type": "string", "description": "File content to write."},
                    },
                    "required": ["path", "content"],
                },
            },
            {
                "name": "run_shell",
                "description": "Run a non-interactive shell command inside cwd (bounded timeout and output).",
                "input_schema": {
                    "type": "object",
                    "properties": {
                        "command": {"type": "string", "description": "Shell command to run via bash -c."},
                        "timeout": {"type": "integer", "minimum": 1, "maximum": 120, "description": "Seconds (default 30)."},
                    },
                    "required": ["command"],
                },
            },
        ])
    return tools


def _truncate(text: str, cap: int = MAX_TOOL_OUTPUT) -> str:
    if len(text) <= cap:
        return text
    return text[:cap] + f"\n... [truncated {len(text) - cap} chars]"


def _resolve(base: pathlib.Path, raw: str) -> pathlib.Path:
    p = pathlib.Path(raw)
    return p if p.is_absolute() else (base / p)


def execute_tool(lane: dict, name: str, inp: dict) -> tuple[str, bool]:
    cwd = pathlib.Path(lane.get("cwd") or ".").resolve()
    out_dir = pathlib.Path(lane["out_dir"]).resolve()
    read_only = bool(lane.get("read_only", False))
    try:
        if name == "read_file":
            p = _resolve(cwd, str(inp["path"])).resolve()
            if not p.is_file():
                return f"File not found: {p}", True
            offset = max(1, int(inp.get("offset") or 1))
            limit = min(400, max(1, int(inp.get("limit") or 200)))
            lines = p.read_text(errors="replace").splitlines()
            chunk = lines[offset - 1 : offset - 1 + limit]
            numbered = [f"{offset + i:5d}: {ln}" for i, ln in enumerate(chunk)]
            header = f"# {p} (lines {offset}-{offset + len(chunk) - 1} of {len(lines)})\n"
            return _truncate(header + "\n".join(numbered)), False

        if name == "grep_files":
            p = _resolve(cwd, str(inp["path"])).resolve()
            if not p.exists():
                return f"Path not found: {p}", True
            proc = subprocess.run(
                ["grep", "-rnE", "--binary-files=without-match", str(inp["pattern"]), str(p)],
                capture_output=True, text=True, timeout=20,
            )
            lines = proc.stdout.splitlines()[:120]
            if not lines:
                return "(no matches)", False
            return _truncate("\n".join(lines)), False

        if name == "list_dir":
            p = _resolve(cwd, str(inp["path"])).resolve()
            if not p.is_dir():
                return f"Not a directory: {p}", True
            entries = sorted(e.name + ("/" if e.is_dir() else "") for e in p.iterdir())[:200]
            return "\n".join(entries) or "(empty)", False

        if name == "write_file":
            if read_only:
                return "write_file is disabled for read_only lanes", True
            target = _resolve(out_dir, str(inp["path"])).resolve()
            try:
                target.relative_to(out_dir)
            except ValueError:
                return f"Refused write outside lane out_dir ({out_dir}): {target}", True
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_text(str(inp["content"]))
            return f"Wrote {len(str(inp['content']))} chars to {target}", False

        if name == "run_shell":
            if read_only:
                return "run_shell is disabled for read_only lanes", True
            timeout = min(120, max(1, int(inp.get("timeout") or 30)))
            proc = subprocess.run(
                ["bash", "-c", str(inp["command"])],
                cwd=str(cwd), stdin=subprocess.DEVNULL,
                capture_output=True, text=True, timeout=timeout,
            )
            combined = f"exit_code={proc.returncode}\n"
            if proc.stdout:
                combined += proc.stdout
            if proc.stderr:
                combined += f"\n[stderr]\n{proc.stderr}"
            return _truncate(combined.strip()), proc.returncode != 0

        return f"Unknown tool: {name}", True
    except subprocess.TimeoutExpired:
        return f"Tool {name} timed out", True
    except Exception as exc:
        return f"Tool {name} error ({type(exc).__name__}): {exc}", True


class BatchAPI:
    def __init__(self, base_url: str, api_key: str):
        self.base_url = base_url.rstrip("/")
        self.headers = {
            "Authorization": f"Bearer {api_key}",
            "x-api-key": api_key,
            "anthropic-version": "2023-06-01",
            "Content-Type": "application/json",
        }

    def create(self, requests: list[dict]) -> dict:
        req = urllib.request.Request(
            f"{self.base_url}/v1/messages/batches",
            data=json.dumps({"requests": requests}).encode(),
            method="POST", headers=self.headers,
        )
        with urllib.request.urlopen(req, timeout=90) as r:
            return json.loads(r.read().decode())

    def status(self, batch_id: str) -> dict:
        req = urllib.request.Request(
            f"{self.base_url}/v1/messages/batches/{batch_id}",
            headers=self.headers,
        )
        with urllib.request.urlopen(req, timeout=30) as r:
            return json.loads(r.read().decode())

    def results(self, batch_id: str) -> list[dict]:
        req = urllib.request.Request(
            f"{self.base_url}/v1/messages/batches/{batch_id}/results",
            headers=self.headers,
        )
        with urllib.request.urlopen(req, timeout=120) as r:
            raw = r.read().decode()
        return [json.loads(line) for line in raw.splitlines() if line.strip()]


def _cached_messages(messages: list[dict]) -> list[dict]:
    out = [dict(m) for m in messages]
    if not out:
        return out
    last = out[-1]
    if last.get("role") == "user":
        content = last.get("content")
        if isinstance(content, str):
            last["content"] = [{"type": "text", "text": content, "cache_control": {"type": "ephemeral"}}]
        elif isinstance(content, list) and content:
            blocks = [dict(b) for b in content]
            blocks[-1]["cache_control"] = {"type": "ephemeral"}
            last["content"] = blocks
    return out


def _save_state(path: pathlib.Path, state: dict) -> None:
    tmp = path.with_suffix(".json.tmp")
    tmp.write_text(json.dumps(state, indent=2) + "\n")
    os.replace(tmp, path)


def _write_lane_outputs(lane: dict) -> None:
    out_dir = pathlib.Path(lane["out_dir"])
    out_dir.mkdir(parents=True, exist_ok=True)
    with open(out_dir / "transcript.jsonl", "w") as f:
        for m in lane["messages"]:
            f.write(json.dumps(m) + "\n")
    (out_dir / "FINAL.md").write_text((lane.get("final_text") or "") + "\n")
    status_line = f"{lane['status']}: turns={lane['turns']} stop={lane.get('stop_reason', '')}"
    if lane.get("error"):
        status_line += f" error={lane['error']}"
    (out_dir / "STATUS").write_text(status_line + "\n")


def run_wave(
    manifest: list[dict],
    work_dir: pathlib.Path,
    api: BatchAPI,
    poll_sec: float = 15.0,
    max_workers: int = 8,
    sleep_fn=time.sleep,
) -> dict:
    work_dir.mkdir(parents=True, exist_ok=True)
    state_path = work_dir / "state.json"

    if state_path.exists():
        state = json.loads(state_path.read_text())
    else:
        lanes = {}
        for idx, spec in enumerate(manifest):
            lid = spec["lane_id"]
            out_dir = pathlib.Path(spec.get("out_dir") or (work_dir / lid)).resolve()
            out_dir.mkdir(parents=True, exist_ok=True)
            lanes[lid] = {
                "lane_id": lid,
                "custom_id": f"lane-{idx:04d}",
                "model": spec.get("model") or DEFAULT_MODEL,
                "max_tokens": int(spec.get("max_tokens") or 8000),
                "max_turns": int(spec.get("max_turns") or 12),
                "read_only": bool(spec.get("read_only", False)),
                "cwd": str(pathlib.Path(spec.get("cwd") or ".").resolve()),
                "out_dir": str(out_dir),
                "system": spec.get("system") or "",
                "messages": [{"role": "user", "content": spec["prompt"]}],
                "status": "active",
                "turns": 0,
                "stop_reason": None,
                "final_text": "",
                "error": None,
                "usage": {"input_tokens": 0, "output_tokens": 0, "cache_read_input_tokens": 0},
            }
        state = {"round": 0, "pending_batch_id": None, "lanes": lanes}
        _save_state(state_path, state)

    by_cid = {l["custom_id"]: lid for lid, l in state["lanes"].items()}

    while True:
        active = [l for l in state["lanes"].values() if l["status"] == "active"]
        if not active:
            break

        batch_id = state.get("pending_batch_id")
        if not batch_id:
            state["round"] += 1
            reqs = []
            for l in active:
                if l["turns"] >= l["max_turns"]:
                    l["status"] = "blocked"
                    l["error"] = f"reached max_turns={l['max_turns']}"
                    _write_lane_outputs(l)
                    continue
                params = {
                    "model": l["model"],
                    "max_tokens": l["max_tokens"],
                    "tools": tool_schemas(l["read_only"]),
                    "messages": _cached_messages(l["messages"]),
                }
                if l["system"]:
                    params["system"] = [{"type": "text", "text": l["system"], "cache_control": {"type": "ephemeral"}}]
                reqs.append({"custom_id": l["custom_id"], "params": params})

            if not reqs:
                _save_state(state_path, state)
                break

            resp = api.create(reqs)
            batch_id = resp["id"]
            state["pending_batch_id"] = batch_id
            _save_state(state_path, state)
            print(f"[round {state['round']}] submitted batch {batch_id} ({len(reqs)} active lanes)", flush=True)

        while True:
            st = api.status(batch_id)
            if st.get("processing_status") == "ended":
                break
            sleep_fn(poll_sec)

        records = api.results(batch_id)
        tool_jobs: list[tuple[str, str, str, dict]] = []
        pending_tool_lanes: dict[str, list[dict]] = {}

        for rec in records:
            lid = by_cid.get(rec["custom_id"])
            if not lid:
                continue
            lane = state["lanes"][lid]
            lane["turns"] += 1
            res = rec.get("result") or {}
            if res.get("type") != "succeeded":
                lane["status"] = "blocked"
                lane["stop_reason"] = res.get("type")
                lane["error"] = json.dumps(res.get("error") or res)[:240]
                _write_lane_outputs(lane)
                continue

            msg = res["message"]
            usage = msg.get("usage") or {}
            for k in ("input_tokens", "output_tokens", "cache_read_input_tokens"):
                lane["usage"][k] = lane["usage"].get(k, 0) + int(usage.get(k) or 0)

            content = msg.get("content") or []
            stop_reason = msg.get("stop_reason")
            lane["stop_reason"] = stop_reason
            lane["messages"].append({"role": "assistant", "content": content})

            texts = [b.get("text", "") for b in content if isinstance(b, dict) and b.get("type") == "text"]
            if any(t.strip() for t in texts):
                lane["final_text"] = "\n".join(t for t in texts if t.strip()).strip()

            tool_uses = [b for b in content if isinstance(b, dict) and b.get("type") == "tool_use"]
            if stop_reason == "refusal":
                lane["status"] = "blocked"
                lane["error"] = "refusal"
                _write_lane_outputs(lane)
            elif tool_uses:
                pending_tool_lanes[lid] = []
                for tu in tool_uses:
                    tool_jobs.append((lid, tu["id"], tu["name"], tu.get("input") or {}))
            else:
                lane["status"] = "done"
                _write_lane_outputs(lane)

        if tool_jobs:
            with concurrent.futures.ThreadPoolExecutor(max_workers=max_workers) as pool:
                futs = {
                    pool.submit(execute_tool, state["lanes"][lid], tname, tinp): (lid, tuid)
                    for lid, tuid, tname, tinp in tool_jobs
                }
                for fut in concurrent.futures.as_completed(futs):
                    lid, tuid = futs[fut]
                    out_text, is_err = fut.result()
                    pending_tool_lanes[lid].append({
                        "type": "tool_result",
                        "tool_use_id": tuid,
                        "content": out_text,
                        "is_error": is_err,
                    })
            for lid, results_list in pending_tool_lanes.items():
                state["lanes"][lid]["messages"].append({"role": "user", "content": results_list})

        state["pending_batch_id"] = None
        _save_state(state_path, state)
        done_n = sum(1 for l in state["lanes"].values() if l["status"] == "done")
        blk_n = sum(1 for l in state["lanes"].values() if l["status"] == "blocked")
        act_n = sum(1 for l in state["lanes"].values() if l["status"] == "active")
        print(f"[round {state['round']}] done={done_n} blocked={blk_n} active={act_n} tools_run={len(tool_jobs)}", flush=True)

    return state


def main() -> int:
    ap = argparse.ArgumentParser(description="Lock-step multi-turn Anthropic Batch API driver.")
    ap.add_argument("--manifest", required=True, help="JSON list of lane specs.")
    ap.add_argument("--work-dir", required=True, help="Directory for state.json and per-lane outputs.")
    ap.add_argument("--base-url", default=DEFAULT_BASE_URL)
    ap.add_argument("--auth-path", default=None)
    ap.add_argument("--poll-sec", type=float, default=15.0)
    ap.add_argument("--max-workers", type=int, default=8)
    args = ap.parse_args()

    manifest = json.loads(pathlib.Path(args.manifest).read_text())
    api = BatchAPI(args.base_url, load_api_key(args.auth_path))
    state = run_wave(manifest, pathlib.Path(args.work_dir), api, poll_sec=args.poll_sec, max_workers=args.max_workers)
    summary = {lid: {"status": l["status"], "turns": l["turns"], "stop": l["stop_reason"], "usage": l["usage"]}
               for lid, l in state["lanes"].items()}
    print(json.dumps(summary, indent=2))
    return 0 if all(l["status"] == "done" for l in state["lanes"].values()) else 1


if __name__ == "__main__":
    sys.exit(main())
