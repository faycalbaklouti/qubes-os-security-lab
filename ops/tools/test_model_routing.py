import json
from pathlib import Path
import re
import subprocess
import sys
import time

import pytest

HERE = Path(__file__).parent
OPUS = "anthropic/claude-opus-5-5"
FABLE = "anthropic/claude-fable-5-2"
SONNET56 = "ai-gateway-anthropic/claude-sonnet-5-6"
SONNET55 = "ai-gateway-anthropic/claude-sonnet-5-5"
SOL = "openai/gpt-6.2-sol"
ASTRA = "openai/gpt-6.3-astra"
GEMINI = "ai-gateway/gemini/gemini-4-neon"


@pytest.mark.parametrize("script", sorted(HERE.glob("*.sh")), ids=lambda p: p.name)
def test_shell_syntax(script: Path) -> None:
    subprocess.run(["bash", "-n", script], check=True, timeout=5)


@pytest.fixture
def lab(tmp_path: Path, monkeypatch: pytest.MonkeyPatch) -> Path:
    """Run one pass against temporary lane and ledger trees. No network or agent starts."""
    roots = {"/home/user/sec/ledger": "ledger", "/srv/lanes": "lanes",
             "/srv/qubes-lab/runs/completion-20261212": "runs", "/root/.omo/agent": "agent"}
    for folder in roots.values():
        (tmp_path / folder).mkdir()
    for source in HERE.iterdir():
        if source.suffix not in {".sh", ".py"} or source.name.startswith("test_"):
            continue
        script = re.sub("|".join(map(re.escape, roots)), lambda m: str(tmp_path / roots[m[0]]), source.read_text())
        (tmp_path / "ledger" / source.name).write_text(script)
    monkeypatch.chdir(tmp_path)
    monkeypatch.setenv("PATH", f"{tmp_path}:/usr/bin:/bin")
    for key in ("WRITER_LANE", "PROSE_WRITER_LANE", "LANE_HOST", "LANE_RUNNERS",
                "REFUSAL_FALLBACK_CHAIN", "SENPI_NO_FALLBACK", "FABLE_RESUME_CAP"):
        monkeypatch.delenv(key, raising=False)
    scripts = {
        "ssh": r'''
            host=${@: -2:1}
            cmd=${!#}
            [[ $host != lanes4 ]] || exit 255
            case "$cmd" in
              "setsid "*) exit 0 ;;
              *"/v1/models"*) echo "$cmd" >> probes; [[ $cmd == *"claude-sonnet-5-5"* ]] && echo pong ;;
              *) bash -c "$cmd" ;;
            esac''',
        "scp": 'dest=${!#}; cp "${@: -2:1}" "${dest#*:}"',
        "lanes/run_lane_rpc.py": 'echo "$2 $3 ${SENPI_NO_FALLBACK:-0} ${REFUSAL_FALLBACK_CHAIN:-}"',
        "ledger/remote_resume.sh": 'echo "$1 $2 $3" >> resumed',
    }
    for name, body in scripts.items():
        path = tmp_path / name
        path.write_text("#!/bin/bash\n" + body + "\n")
        path.chmod(0o755)
    (tmp_path / "agent/refusal-fallback.json").write_text(json.dumps({"chain": [GEMINI + ":high", SONNET56 + ":high"]}))
    for name in ("lane_status.watch", "resume-priority.globs", "brief.md"):
        (tmp_path / "ledger" / name).touch()
    return tmp_path


def gate(state: str, age: int = 0, model: str = SONNET56) -> None:
    report = f"{state} {int(time.time()) - age} {model}\n"
    Path("ledger/fable.state").write_text(report)
    Path("lanes/.fable.state").write_text(report)


def run(*args: str) -> str:
    return subprocess.run(args, text=True, capture_output=True, check=True, timeout=10).stdout


def one_pass(script: str) -> str:
    return run("bash", "-c", 'sleep() { exit 0; }; source "$1"', "test", "ledger/" + script)


def test_gate_probes_sonnet_routes_via_models_catalog_and_mirrors_first_answer(lab: Path) -> None:
    one_pass("fable_gate.sh")
    probes = (lab / "probes").read_text().splitlines()
    assert len(probes) == 2
    assert "claude-sonnet-5-6" in probes[0]
    assert "claude-sonnet-5-5" in probes[1]
    assert all("fable" not in s and "opus" not in s and "/v1/models" in s for s in probes)
    for path in ("ledger/fable.state", "lanes/.fable.state"):
        assert (lab / path).read_text().split()[::2] == ["up", SONNET55]


@pytest.mark.parametrize("age", [0, 1800])
def test_queue_holds_only_unavailable_routes_and_marks_prose(lab: Path, age: int) -> None:
    gate("down", age)
    queue = lab / "jobs"
    queue.write_text(f"CODE {SONNET56} high ledger/brief.md writer\n"
                     f"VERIFY-ver {FABLE} max ledger/brief.md\n"
                     f"PROSE {SONNET56} high ledger/brief.md prose-writer\n"
                     f"WAIT {SONNET56} high ledger/brief.md prose-writer after=CODE\n"
                     f"GPT {SOL} high ledger/brief.md\n"
                     f"OTHER {GEMINI} high ledger/brief.md\n")
    run(sys.executable, "-c", "import runpy,sys,time; "
        "sys.argv=sys.argv[1:]; _sleep=time.sleep; "
        "time.sleep=lambda seconds: sys.exit(0) if seconds>=1 else _sleep(seconds); "
        "runpy.run_path(sys.argv[0])", "ledger/lane_queue.py", "jobs", "3" if not age else "5")
    started = (lab / "ledger/lane_status.watch").read_text().splitlines()
    assert started == (["CODE", "VERIFY-ver", "PROSE", "GPT", "OTHER"] if age else ["VERIFY-ver", "GPT", "OTHER"])
    assert (lab / "lanes/VERIFY-ver/lane.conf").read_text().strip() == f"{ASTRA} high"
    assert (lab / "lanes/GPT/lane.conf").read_text().strip() == f"{ASTRA} high"
    assert not (lab / "lanes/GPT/writer").exists()
    if age:
        prose = lab / "lanes/PROSE"
        assert (prose / "writer").exists() and (prose / "prose-writer").exists()
        assert (prose / "lane.conf").read_text().strip() == f"{SONNET56} high"
        assert (lab / "lanes/CODE/writer").exists() and not (lab / "lanes/CODE/prose-writer").exists()
    else:
        assert not (lab / "lanes/PROSE").exists()


def test_prose_flag_alone_installs_both_markers(lab: Path, monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setenv("PROSE_WRITER_LANE", "1")
    run("bash", "ledger/remote_lane.sh", "TEXT", SONNET56, "high", "ledger/brief.md")
    for name in ("writer", "prose-writer"):
        assert (lab / "lanes/TEXT" / name).is_file()


def test_input_cannot_promote_a_code_writer(lab: Path, monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setenv("WRITER_LANE", "1")
    (lab / "prose-writer").touch()
    with pytest.raises(subprocess.CalledProcessError) as failed:
        run("bash", "ledger/remote_lane.sh", "CODE", SONNET56, "high", "ledger/brief.md", "prose-writer")
    assert failed.value.returncode == 2
    assert not (lab / "lanes/CODE/prose-writer").exists()


def test_verifier_conflict_cannot_persist_gemini_for_a_writer(lab: Path) -> None:
    (lab / "lanes/BASE").mkdir()
    (lab / "lanes/BASE/out.jsonl").write_text('{"model":"claude-opus-5-5"}\n')
    d = lab / "lanes/BASE-ver"
    d.mkdir()
    (d / "writer").touch()
    (d / "lane.conf").write_text(f"{SONNET56} high\n")
    with pytest.raises(subprocess.CalledProcessError) as failed:
        run("bash", "ledger/run_lane2.sh", "BASE-ver", SONNET56, "high")
    assert failed.value.returncode == 2
    assert (d / "lane.conf").read_text() == f"{SONNET56} high\n"
    assert not (d / "started.at").exists()


@pytest.mark.parametrize("model,prose", [
    (SOL, False), (SOL, True), (ASTRA, False), (ASTRA, True),
    (GEMINI, False), (GEMINI, True),
    ("claude-sonnet-5-6", False), ("claude-sonnet-5-6", True),
    ("ai-gateway-bedrock/bedrock/anthropic.claude-sonnet-5-6", True),
    ("gpt-6.3-astra-other", True),
])
def test_forbidden_primary_never_starts(lab: Path, model: str, prose: bool) -> None:
    d = lab / "lanes/JOB"
    d.mkdir()
    (d / "writer").touch()
    if prose:
        (d / "prose-writer").touch()
    with pytest.raises(subprocess.CalledProcessError) as failed:
        run("bash", "ledger/run_lane2.sh", "JOB", model, "high")
    assert failed.value.returncode == 2
    assert not (d / "started.at").exists()


@pytest.mark.parametrize("age", [0, 1800])
def test_resume_holds_do_not_consume_attempts(lab: Path, age: int) -> None:
    gate("down", age)
    for lane, model in [("CODE", OPUS), ("CODE_BAD", ASTRA), ("CHECK-ver", FABLE), ("CHECK-XFAM", OPUS),
                        ("BAD-ver", "google/gemini-4-neon-preview"),
                        ("TEXT", FABLE), ("GPT", SOL), ("GOOGLE", GEMINI)]:
        d = lab / "lanes" / lane
        d.mkdir()
        (d / "exit.code").write_text("1\n")
        (d / "started.at").write_text("start\n")
        (d / "lane.conf").write_text(f"{model} high\n")
        if lane in {"CODE", "CODE_BAD", "TEXT"}:
            (d / "writer").touch()
        if lane == "TEXT":
            (d / "prose-writer").touch()
    one_pass("lane_exit_watch.sh")
    expected = {
        f"GPT {ASTRA} high", f"GOOGLE {GEMINI} high",
        f"CHECK-ver {ASTRA} high", f"CHECK-XFAM {ASTRA} high",
    }
    if age:
        expected.update({f"CODE {SONNET56} high", f"TEXT {SONNET56} high"})
    assert set((lab / "resumed").read_text().splitlines()) == expected
    state_expected = {line.split()[0] + " start" for line in expected} | {"BAD-ver start"}
    if age:
        state_expected.add("CODE_BAD start")
    assert set((lab / "ledger/lane_exit.state").read_text().splitlines()) == state_expected


@pytest.mark.parametrize("model,prose,st,age,chosen,thinking", [
    (FABLE, False, "up", 0, SONNET56, "high"), (OPUS, False, "down", 0, SONNET56, "high"),
    (SONNET56, False, "up", 0, SONNET56, "high"), (SONNET55, False, "down", 0, SONNET55, "high"),
    (OPUS, True, "up", 0, SONNET56, "high"), (OPUS, True, "down", 1800, SONNET56, "high"),
    (FABLE, True, "down", 0, SONNET56, "high"), (SONNET56, True, "down", 0, SONNET56, "high"),
])
def test_runner_primary_and_refusal_routes(lab: Path, model: str, prose: bool, st: str,
                                           age: int, chosen: str, thinking: str) -> None:
    gate(st, age)
    d = lab / "lanes/JOB"
    d.mkdir()
    (d / "writer").touch()
    if prose:
        (d / "prose-writer").touch()
    result = run("bash", "ledger/run_lane2.sh", "JOB", model, "high" if model in {SONNET56, SONNET55} else "max")
    primary, level, disabled, chain = result.split()
    assert (primary, level, disabled) == (chosen, thinking, "0")
    assert chain.split(",") == [SONNET56 + ":high", SONNET55 + ":high"]
    if model != chosen:
        assert chosen in (d / "family.note").read_text()


def test_outage_does_not_restore_excluded_verifier_family(lab: Path) -> None:
    gate("down")
    d = lab / "lanes/VERIFY"
    d.mkdir()
    (d / "exclude_family").write_text("google\nopenai\n")
    assert run("bash", "ledger/run_lane2.sh", "VERIFY", ASTRA, "high").split() == [ASTRA, "high", "1"]


@pytest.mark.parametrize("model,prose,stop", [
    ("claude-opus-5-5", False, True), ("claude-fable-5-2", False, True),
    (SONNET56, False, False), (SONNET55, False, False), ("anthropic/claude-sonnet-5-6", False, False),
    ("openrouter/anthropic/claude-sonnet-5.6", False, True), ("claude-sonnet-5-6", False, True),
    ("ai-gateway-bedrock/bedrock/anthropic.claude-sonnet-5-6", False, True),
    (ASTRA, False, True), ("gpt-6.2-sol", False, True),
    (GEMINI, False, True), (GEMINI, True, True),
    (OPUS, True, True), (FABLE, True, True), (SONNET56, True, False), (SONNET55, True, False),
    ("claude-sonnet-5-6", True, True), ("anthropic/claude-sonnet-5-5", True, False),
    ("gpt-6.3-astra", True, True), (ASTRA, True, True), (SOL, True, True),
    ("ai-gateway-responses/" + ASTRA, True, True),
    ("gpt-6.2-sol-preview", True, True), ("other", True, True), ("gpt-6x3-astra", True, True),
])
def test_guard_reports_only_the_disallowed_span(lab: Path, model: str, prose: bool, stop: bool) -> None:
    d = lab / "lanes/JOB"
    d.mkdir()
    for marker in ("started.at", "writer"):
        (d / marker).touch()
    if prose:
        (d / "prose-writer").touch()
    turns = [(GEMINI, "stop"), (SONNET56, "stop"), (model, "stop"), (GEMINI, "error")]
    (d / "out.jsonl").write_text("".join(json.dumps({
        "type": "message_end", "message": {"role": "assistant", "model": route,
                                          "stopReason": reason, "timestamp": n * 1000}
    }) + "\n" for n, (route, reason) in enumerate(turns, 1)))
    result = run(sys.executable, "ledger/writer_gemini_guard.py")
    assert result == ("ON-GEMINI JOB 1970-01-01T00:00:03Z\n" if stop else "")


@pytest.mark.parametrize("age", [0, 1800])
def test_docs_refresh_records_one_prose_launch(lab: Path, age: int) -> None:
    gate("down", age)
    (lab / "runs/OLD").mkdir()
    (lab / "runs/OLD/STATUS").write_text("done\n")
    (lab / "runs/OLD/PUBLISHED.md").touch()
    (lab / "ledger/docs.queue").write_text(f"OLD {SONNET56} high brief writer\n")
    (lab / "ledger/briefs").mkdir()
    for name in ("REMOTE-LANE-HEADER.md", "DOCS-REFRESH.template.md", "DOCS-FABLE.template.md"):
        (lab / "ledger/briefs" / name).touch()
    one_pass("docs_loop.sh")
    if not age:
        assert (lab / "ledger/docs_loop.state").read_text() == ""
        assert not list((lab / "lanes").glob("DOCS-REFRESH-*"))
        assert not (lab / "ledger/docs_loop.launch").exists()
        return
    _, _, lane = (lab / "ledger/docs_loop.state").read_text().split()
    d = lab / "lanes" / lane
    assert (d / "writer").exists() and (d / "prose-writer").exists()
    assert (d / "lane.conf").read_text().strip() == f"{SONNET56} high"
    assert not (lab / "ledger/docs_loop.launch").exists()


def test_prose_writer_rejects_cached_openrouter_state(lab: Path, monkeypatch: pytest.MonkeyPatch) -> None:
    import importlib.util
    spec = importlib.util.spec_from_file_location("prose_writer_test", lab / "ledger/prose_writer.py")
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    for bad in ("ai-gateway/openrouter/anthropic/claude-sonnet-5.6",
                "ai-gateway-bedrock/bedrock/anthropic.claude-sonnet-5-6",
                "claude-sonnet-5-6"):
        (lab / "lanes/.fable.state").write_text(f"up {int(time.time())} {bad}\n")
        assert mod.writer_model() == SONNET56
        assert not mod.DIRECT_CLAUDE_RE.fullmatch(bad)
    assert mod.DIRECT_CLAUDE_RE.fullmatch(SONNET56)
    assert mod.DIRECT_CLAUDE_RE.fullmatch("anthropic/claude-sonnet-5-6")


def test_unmarked_resumed_lane_cannot_keep_openrouter_or_sonnet_when_gate_unknown(lab: Path) -> None:
    d = lab / "lanes/UNMARKED"
    d.mkdir()
    result = run("bash", "ledger/run_lane2.sh", "UNMARKED", "ai-gateway/openrouter/anthropic/claude-sonnet-5.6", "high")
    primary, _, _, chain = result.split()
    assert primary == ASTRA
    assert "openrouter" not in result and "sonnet" not in chain
    d2 = lab / "lanes/UNMARKED_SONNET"
    d2.mkdir()
    result2 = run("bash", "ledger/run_lane2.sh", "UNMARKED_SONNET", SONNET56, "high")
    assert result2.split()[0] == ASTRA and "sonnet" not in result2
    w = lab / "lanes/MARKED_WRITER"
    w.mkdir()
    (w / "writer").touch()
    assert run("bash", "ledger/run_lane2.sh", "MARKED_WRITER", "ai-gateway/openrouter/anthropic/claude-sonnet-5.6", "high").split()[0] == SONNET56
    with pytest.raises(subprocess.CalledProcessError) as failed:
        run("bash", "ledger/run_lane2.sh", "UNMARKED", "ai-gateway/openrouter/other/model", "high")
    assert failed.value.returncode == 2


def test_gate_sanitizes_malformed_cached_model_with_apostrophe(lab: Path) -> None:
    # Make all /v1/models probes fail so cached prevm is exercised on the down path
    ssh_path = lab / "ssh"
    ssh_path.write_text(ssh_path.read_text().replace('&& echo pong', '&& false'))
    (lab / "ledger/fable.state").write_text("down 0 bad'quote\n")
    one_pass("fable_gate.sh")
    state = (lab / "ledger/fable.state").read_text()
    assert "'" not in state and state.split()[::2] == ["down", "-"]
    assert (lab / "lanes/.fable.state").read_text().split()[::2] == ["down", "-"]


def test_unmarked_lane_strips_inherited_openrouter_fallback_chain(lab: Path, monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setenv(
        "REFUSAL_FALLBACK_CHAIN",
        "ai-gateway/openrouter/anthropic/claude-sonnet-5.6:high,ai-gateway-anthropic/claude-sonnet-5-6:high,"
        "ai-gateway-responses/openai/gpt-6.3-astra:high,ai-gateway-google/gemini-4-neon:xhigh,"
        "anthropic/claude-fable-5-2:max,anthropic/claude-opus-5-5:max,openai/gpt-6.2-sol:high,openai/gpt-6.3-astra:high",
    )
    d = lab / "lanes/UNMARKED_CHAIN"
    d.mkdir()
    result = run("bash", "ledger/run_lane2.sh", "UNMARKED_CHAIN", "ai-gateway-responses/openai/gpt-6.3-astra", "high")
    for bad in ("openrouter", "fable", "opus", "sol", "sonnet", "claude", "ai-gateway-responses", "ai-gateway-google"):
        assert bad not in result
    assert result.split()[0] == ASTRA
    assert result.split()[3] == "openai/gpt-6.3-astra:high"
    for bad_m in ("unknown/random-model", "google/gemini-4-neon-preview"):
        with pytest.raises(subprocess.CalledProcessError) as failed:
            run("bash", "ledger/run_lane2.sh", "UNMARKED_CHAIN", bad_m, "high")
        assert failed.value.returncode == 2
    # Also reject unknown primary on a *-ver lane before verifier auto-switch!
    (lab / "lanes/FIND").mkdir()
    (lab / "lanes/FIND/out.jsonl").write_text('{"model":"gpt-6.3-astra"}\n')
    (lab / "lanes/FIND-ver").mkdir()
    with pytest.raises(subprocess.CalledProcessError) as failed_ver:
        run("bash", "ledger/run_lane2.sh", "FIND-ver", "openai/unknown-gpt", "high")
    assert failed_ver.value.returncode == 2


def test_two_tier_policy_bans_fable_opus_and_sol_across_configs_and_council(lab: Path) -> None:
    # Unmarked Fable/Opus lane rewrites directly to Astra
    for legacy in (FABLE, OPUS):
        d = lab / f"lanes/UNMARKED_{legacy.split('/')[-1]}"
        d.mkdir()
        primary, level, *_ = run("bash", "ledger/run_lane2.sh", d.name, legacy, "max").split()
        assert (primary, level) == (ASTRA, "high")

    # prose_writer rejects cached Fable/Opus in .fable.state
    import importlib.util
    spec = importlib.util.spec_from_file_location("pw_check", lab / "ledger/prose_writer.py")
    pw = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(pw)
    for banned in (FABLE, OPUS):
        (lab / "lanes/.fable.state").write_text(f"up {int(time.time())} {banned}\n")
        assert pw.writer_model() == SONNET56
        assert not pw.DIRECT_CLAUDE_RE.fullmatch(banned)

    # council.py POOL contains ONLY Astra, Neon, Carbon
    cspec = importlib.util.spec_from_file_location("council_check", lab / "ledger/council.py")
    cmod = importlib.util.module_from_spec(cspec)
    cspec.loader.exec_module(cmod)
    assert [m for m, _ in cmod.POOL] == [ASTRA, GEMINI, "ai-gateway/gemini/gemini-4-carbon"]

