#!/usr/bin/env python3
import json
import sys
from collections import Counter
from pathlib import Path

try_dir = Path(sys.argv[1])
events = []
for line in (try_dir / "events.jsonl").read_text(errors="replace").splitlines():
    if line.startswith("{"):
        try:
            events.append(json.loads(line))
        except json.JSONDecodeError:
            pass

assistant = [e["message"] for e in events if e.get("type") == "message_end" and e["message"].get("role") == "assistant"]
models = Counter(f"{m.get('provider')}/{m.get('model')}" for m in assistant)
stops = Counter(m.get("stopReason") for m in assistant)
tool_calls, server_items, errors = [], [], []
for m in assistant:
    for c in m.get("content") or []:
        if not isinstance(c, dict):
            continue
        if c.get("type") == "toolCall":
            args = c.get("arguments") or {}
            tool_calls.append(f"{c.get('name')} {json.dumps(args)[:160]}")
        elif c.get("type") not in ("text", "thinking"):
            server_items.append(c.get("type"))
    if m.get("errorMessage"):
        errors.append(m["errorMessage"][:300])

final_text = ""
for m in reversed(assistant):
    texts = [c.get("text", "") for c in m.get("content") or [] if isinstance(c, dict) and c.get("type") == "text"]
    if any(t.strip() for t in texts):
        final_text = "\n".join(texts).strip()
        break

(try_dir / "VERDICT-GPT-06C.md").write_text(final_text + "\n")
retries = [e.get("willRetry") for e in events if e.get("type") == "agent_end"]
record = [
    f"Run: {try_dir} (started {(try_dir / 'started.at').read_text().strip()}, ended {(try_dir / 'ended.at').read_text().strip()}, {(try_dir / 'exit.code').read_text().strip()})",
    f"Assistant messages by model: {dict(models)}",
    f"Stop reasons: {dict(stops)}",
    f"agent_end willRetry values: {retries}",
    f"Tool calls ({len(tool_calls)}):",
    *[f"  {t}" for t in tool_calls],
    f"Content items other than text, thinking and tool calls (server tools such as web search would appear here): {server_items or 'none'}",
    f"Error messages: {errors or 'none'}",
    f"Final answer: {len(final_text)} characters, written to VERDICT-GPT-06C.md",
]
(try_dir / "VERDICT-GPT-06C.models").write_text("\n".join(record) + "\n")
print("\n".join(record))
