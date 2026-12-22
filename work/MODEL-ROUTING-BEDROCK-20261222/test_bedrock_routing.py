#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.10"
# dependencies = ["pytest"]
# ///
# ─── How to run ───
# 1. Install uv (if not installed):
#      curl -LsSf https://astral.sh/uv/install.sh | sh
# 2. Run directly (no venv, no pip install needed):
#      uv run test_bedrock_routing.py
# 3. Or make executable and run:
#      chmod +x test_bedrock_routing.py && ./test_bedrock_routing.py
# ──────────────────
from __future__ import annotations

import json
import runpy
import subprocess
import sys
import time
from pathlib import Path
from typing import Final

import pytest

from staged.test_model_routing import ASTRA, FABLE, GEMINI, OPUS, SOL, one_pass, run

pytest_plugins = ("staged.test_model_routing",)
BEDROCK: Final = "ai-gateway-bedrock/bedrock/global.anthropic."
GLOBAL: Final = BEDROCK + "claude-opus-5-5"
GATEWAY: Final = "ai-gateway-" + OPUS
APPROVED: Final = [
    (prefix + model, name)
    for prefix in ("", "anthropic/", "ai-gateway-anthropic/", BEDROCK,
                   "ai-gateway-bedrock/bedrock/anthropic.")
    for model, name in (("claude-opus-5-5", "Claude Opus 5.5"),
                        ("claude-fable-5-2", "Claude Fable 5.2"))
]
REJECTED: Final = [
    "claude-fable-5-1", "anthropic/claude-fable-5-1", BEDROCK + "claude-fable-5-1",
    GEMINI, "anthropic/claude-haiku-5-5", "ai-gateway-anthropic/claude-sonnet-5-5",
    BEDROCK + "claude-sonnet-5-5", "openrouter/" + OPUS, "aihubmix/claude-opus-5-5",
    "ai-gateway-bedrock/bedrock/globalXanthropic.claude-opus-5-5",
    "ai-gateway-bedrock/bedrock/us.anthropic.claude-opus-5-5",
    "ai-gateway-bedrock/claude-opus-5-5", GLOBAL + "-preview", BEDROCK + "gpt-6.2-sol",
    "unknown",
]


@pytest.fixture
def writer(lab: Path) -> Path:
    job = lab / "lanes/JOB"
    job.mkdir()
    (job / "writer").touch()
    return job


@pytest.mark.parametrize("route,credit", APPROVED + [(r, None) for r in REJECTED])
def test_reviewed_author(lab: Path, route: str, credit: str | None) -> None:
    (lab / "ledger/gemini_text_check.py").touch()
    publish = runpy.run_path("ledger/docs_publish.py")
    record = f"# Council DOCS-X, round 1 (prose, docs), author {route}\nRESULT: clean\n"
    message = publish["commit_message"]("DOCS-X", {"DOCS-X": record})
    if credit is None:
        assert message is None
    else:
        assert message == f"docs: rewrite x for clarity\n\nModels used: reviewed draft by {credit}."


@pytest.mark.parametrize("route,stop", [(r, False) for r, _ in APPROVED] +
                         [(r, True) for r in REJECTED + [ASTRA, SOL]])
def test_guard_reads_full_and_split_routes(writer: Path, route: str, stop: bool) -> None:
    (writer / "started.at").touch()
    provider, _, model = route.partition("/")
    for fields in ({"model": route}, {"provider": provider, "model": model}) if model else ({"model": route},):
        message = {"role": "assistant", "timestamp": 1000, **fields}
        (writer / "out.jsonl").write_text(json.dumps({"type": "message_end", "message": message}) + "\n")
        result = run(sys.executable, "ledger/writer_gemini_guard.py")
        assert result == ("ON-GEMINI JOB 1970-01-01T00:00:01Z\n" if stop else ""), fields


@pytest.mark.parametrize("route", [r for r, _ in APPROVED])
def test_writer_starts_on_approved_route(writer: Path, route: str) -> None:
    result = run("bash", "ledger/run_lane2.sh", "JOB", route, "max")
    assert result.split() == [route, "max", "0", ",".join(
        r + ":max" for r in (OPUS, GATEWAY, GLOBAL, "ai-gateway-" + FABLE))]


@pytest.mark.parametrize("route", REJECTED + [SOL, ASTRA])
def test_invalid_writer_cannot_be_remapped_by_gate(writer: Path, route: str) -> None:
    state = writer.parent / ".fable.state"
    for report in ("", f"up {int(time.time())} {OPUS}\n", f"down {int(time.time())} -\n"):
        if report:
            state.write_text(report)
        if report.startswith("down") and route not in (SOL, ASTRA):
            (writer / "prose-writer").touch()
        with pytest.raises(subprocess.CalledProcessError) as failed:
            run("bash", "ledger/run_lane2.sh", "JOB", route, "max")
        assert failed.value.returncode == 2
        assert not (writer / "started.at").exists()


@pytest.mark.parametrize("queued,gate,chosen", [
    (OPUS, GLOBAL, GLOBAL), (FABLE, GLOBAL, GLOBAL), (GLOBAL, OPUS, OPUS),
    (OPUS, BEDROCK + "claude-fable-5-2", OPUS),
    (FABLE, BEDROCK + "claude-fable-5-2", BEDROCK + "claude-fable-5-2"),
    *((OPUS, bad, OPUS) for bad in REJECTED),
])
def test_gate_selection(writer: Path, queued: str, gate: str, chosen: str) -> None:
    (writer.parent / ".fable.state").write_text(f"up {int(time.time())} {gate}\n")
    assert run("bash", "ledger/run_lane2.sh", "JOB", queued, "max").split()[0] == chosen


def test_bedrock_only_probe_starts_prose_on_claude(writer: Path) -> None:
    (writer / "prose-writer").touch()
    ssh = Path("ssh")
    ssh.write_text(ssh.read_text().replace(" --model ai-gateway-anthropic/", f" --model {GLOBAL} "))
    one_pass("fable_gate.sh")
    assert Path("ledger/fable.state").read_text().split()[::2] == ["up", GLOBAL]
    result = run("bash", "ledger/run_lane2.sh", "JOB", OPUS, "max")
    assert result.split()[0] == GLOBAL
    assert result.split()[3].split(",")[:4] == [
        OPUS + ":max", GATEWAY + ":max", GLOBAL + ":max", ASTRA + ":high"]


def test_availability_keeps_existing_priorities_and_ends_with_bedrock() -> None:
    root = Path(__file__).resolve().parent
    patch = json.loads((root / "staged/settings-patch.json").read_text())
    expected = {}
    for model, tail in ((OPUS, []), (FABLE, [OPUS, GATEWAY])):
        gateway = "ai-gateway-" + model
        expected[model] = expected[model.split("/")[1]] = [gateway, *tail, GLOBAL]
        expected[gateway] = [model, *tail, GLOBAL]
    assert patch == {"retry": {"fallbackChains": expected}}


if __name__ == "__main__":
    sys.exit(pytest.main([__file__]))
