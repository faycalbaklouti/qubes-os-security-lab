"""Legacy retries must refuse locally. Exit 1 and notification records are not grants."""

import os
import subprocess
from collections.abc import Iterator
from pathlib import Path
from typing import Final

import pytest

HERE: Final = Path(__file__).parent
LEDGER: Final = Path("sec/ledger")
WORK: Final = Path("worker/SAMPLE")
CENTRAL: Final = Path("central/SAMPLE")
NOTE: Final = "/home/user/sec/ledger/briefs/GENERIC-RESUME.md"
ASTRA: Final = "openai/gpt-6.3-astra"
SONNET: Final = "ai-gateway-anthropic/claude-sonnet-5-6"
NEON: Final = "ai-gateway/gemini/gemini-4-neon"
DIRECT: Final = ("remote_resume", "SAMPLE", ASTRA, "high", NOTE)
IDLE: Final = ("resume_when_idle", "SAMPLE", NOTE)
TOOLS: Final = "bash awk cat cut date grep realpath sed sort tail touch tr"

# Only the two observers get canned replies. Never evaluate a payload or read
# transport stdin. The event log survives command substitution and redirection.
DRIVER: Final = r"""
entry=$1; shift
[[ $UID == 31415 && $EUID == 31415 && $PWD == /home/user && $(<witness) == ok ]] || exit 125
[[ -s sec/ledger/$entry.sh && -s sec/ledger/remote_resume.sh ]] || exit 125
: > /proof/events
mark() { printf '%s\n' "$1" >> /proof/events; }
forbidden() { mark "forbidden:$1"; return 125; }
command_not_found_handle() { forbidden "$1"; }
scp() { forbidden scp; }
kill() { forbidden kill; }
setsid() { forbidden setsid; }
nohup() { forbidden nohup; }
sleep() { wait; mark tick; exit 0; }
realpath() { mark exec:realpath; /bin/realpath "$@"; }
timeout() { [[ ${2-} == ssh ]] || { forbidden timeout; return; }; shift 2; ssh "$@"; }
ssh() {
  case "${entry-}:${@: -2:1}:${!#}" in
    'writer_gemini_guard:aws2:python3 /srv/lanes/writer_gemini_guard.py')
      mark scan
      printf 'ON-GEMINI %s 1970-01-01T00:00:03Z\n' "$(<name)"
      [[ ! -e failed-scan ]] ;;
    'writer_gemini_guard:aws2:bash /srv/lanes/lane_stop.sh SAMPLE')
      mark stop; [[ ! -e failed-stop ]] ;;
    'lane_exit_watch:aws2:for f in /srv/lanes/'*)
      mark jobs
      local w=worker/SAMPLE writer=0
      [[ ! -e $w/writer && ! -e $w/prose-writer ]] || writer=1
      echo "SAMPLE $(<"$w/exit.code") $(<"$w/started.at") 0 0 $writer $(<"$w/lane.conf")" ;;
    'lane_exit_watch:lanes4:for f in /srv/lanes/'*) mark empty ;;
    'lane_exit_watch:aws:R=/srv/qubes-lab/runs/completion-20261212;'*)
      mark statuses; echo __STATUS_READ_OK__ ;;
    *) mark forbidden:ssh; return 255 ;;
  esac
}
bash() {
  [[ ${entry-} == lane_exit_watch && ${1-} == "$HOME/sec/ledger/remote_resume.sh" && ${2-} == SAMPLE ]] ||
    { forbidden bash; return; }
  local rc=0
  PATH=/empty /bin/bash "$@" > /proof/reply 2>&1 || rc=$?
  mark "retry:$rc"
  printf '%s\n' "$(< /proof/reply)"
  return "$rc"
}
export -f mark forbidden command_not_found_handle scp kill setsid nohup sleep realpath timeout ssh bash
case $entry in remote_resume|resume_when_idle) export PATH=/empty ;; esac
trap 'wait' EXIT
source "$HOME/sec/ledger/$entry.sh" "$@"
"""


@pytest.fixture
def home(tmp_path: Path) -> Path:
    root = tmp_path / "home"
    for folder in (WORK, CENTRAL, LEDGER / "briefs", LEDGER / "attempts", LEDGER / "resume-requests", "scratch", "tmp"):
        (root / folder).mkdir(mode=0o700, parents=True)
    for script in ("remote_resume", "resume_when_idle", "writer_gemini_guard", "lane_exit_watch"):
        (root / LEDGER / f"{script}.sh").touch()
    (root / "witness").write_text("ok\n")
    (root / "host").write_text("aws2")
    (root / "name").write_text("SAMPLE")
    (root / LEDGER / "resume-priority.globs").touch()
    (root / LEDGER / "lane_exit.state").touch()
    (root / LEDGER / "briefs/GENERIC-RESUME.md").write_text("fixture note\n")
    (root / "tmp/resume-SAMPLE.md").write_bytes(b"unrelated temporary file\n")
    (root / WORK / "prompt.md").write_bytes(b"synthetic input\n")
    (root / WORK / "out.jsonl").write_bytes(b"synthetic output\n")
    (root / WORK / "lane.conf").write_text(f"{ASTRA} high\n")
    (root / WORK / "started.at").write_text("42\n")
    (root / WORK / "exit.code").write_text("1\n")
    return root


def contents(root: Path) -> Iterator[tuple[Path, bytes | Path | None]]:
    for path in root.rglob("*"):
        if path.is_symlink():
            yield path, path.readlink()
        elif path.is_dir():
            yield path, None
        else:
            assert path.is_file(), path
            yield path, path.read_bytes()


def run(home: Path, argv: tuple[str, ...], sealed: Path | None = None) -> tuple[subprocess.CompletedProcess[str], list[str]]:
    """Only the fixture and its separate observation directory are writable. No unsandboxed fallback."""
    entry = argv[0]
    proof = home.parent / entry
    proof.mkdir()
    cmd = [
        "/usr/bin/bwrap", "--die-with-parent", "--unshare-user", "--uid", "31415", "--gid", "31415",
        "--unshare-net", "--unshare-pid", "--unshare-ipc", "--unshare-uts", "--hostname", "fixture",
        "--cap-drop", "ALL", "--dev", "/dev", "--chdir", "/home/user", "--bind", str(proof), "/proof",
    ]
    for lib in ("lib", "lib64"):
        cmd.extend(("--ro-bind", f"/usr/{lib}", f"/usr/{lib}", "--symlink", f"usr/{lib}", f"/{lib}"))
    for tool in TOOLS.split():
        cmd.extend(("--ro-bind", f"/usr/bin/{tool}", f"/bin/{tool}"))
    for src, dst in ((".", "/home/user"), ("tmp", "/tmp"), ("worker", "/srv/lanes"),
                     ("central", "/srv/qubes-lab/runs/completion-20261212")):
        cmd.extend(("--bind", str(home / src), dst))
    for script in {entry, "remote_resume"}:
        cmd.extend(("--ro-bind", str(HERE / f"{script}.sh"), f"/home/user/sec/ledger/{script}.sh"))

    before = dict(contents(home))
    # Backdate after taking the snapshot. A known read must be visible on this mount.
    watched = [p for p in before if p.suffix in {".md", ".jsonl"} and not p.is_symlink()]
    for path in [*watched, home / "witness"]:
        os.utime(path, (0, 0))
    host = (home / "host").read_text()
    if sealed is not None:
        sealed.chmod(0o600)
    try:
        result = subprocess.run(
            [*cmd, "/bin/bash", "-c", DRIVER, "fixture", *argv],
            env={"PATH": "/bin", "USER": "fixture", "HOME": "/home/user", "TMPDIR": "/home/user/scratch",
                 "LANE_HOST": host, "WRITER_GUARD_HOSTS": host, "LC_ALL": "C"},
            stdin=subprocess.DEVNULL, capture_output=True, text=True, timeout=10, check=False,
        )
    finally:
        if sealed is not None:
            sealed.chmod(0o700)
    assert (proof / "events").is_file(), result.stderr
    events = (proof / "events").read_text().splitlines()
    assert not any(e.startswith("forbidden:") for e in events), events
    assert (home / "witness").stat().st_atime_ns, "fixture cannot observe reads"
    for path in watched:
        assert not path.is_symlink() and path.is_file()
        assert path.stat().st_atime_ns == path.stat().st_mtime_ns == 0, path
    output = result.stdout + result.stderr
    if (proof / "reply").exists():
        assert argv == ("lane_exit_watch",)
        output += (proof / "reply").read_text()
        before[home / LEDGER / "lane_exit.failed"] = b"SAMPLE 42\n"
    for token in ("REMOTE-RESUMED", "RESUMED-WHEN-IDLE", "LANE-AUTO-RESUMED", "REMOTE-LANE-STARTED"):
        assert token not in output
    assert dict(contents(home)) == before
    return result, events


def denied(home: Path, argv: tuple[str, ...] = DIRECT, sealed: Path | None = None) -> None:
    result, events = run(home, argv, sealed)
    assert events == []
    assert result.returncode in (1, 2), result


@pytest.mark.parametrize(("model", "effort"), [(ASTRA, "high"), (ASTRA, "max"), (NEON, "xhigh"),
                                              ("ai-gateway/gemini/gemini-4-carbon", "high")])
def test_even_an_exact_unmarked_tuple_and_exit_one_grant_nothing(home: Path, model: str, effort: str) -> None:
    (home / WORK / "lane.conf").write_text(f"{model} {effort}\n")
    denied(home, ("remote_resume", "SAMPLE", model, effort, NOTE))


@pytest.mark.parametrize("side", [WORK, CENTRAL])
@pytest.mark.parametrize("record", [b"bLoCkEd: hold\r\n\x00", b"DoNe: finished\n", b"working\n", b""])
def test_every_status_is_preserved_without_a_probe(home: Path, side: Path, record: bytes) -> None:
    (home / side / "STATUS").write_bytes(record)
    denied(home)


@pytest.mark.parametrize("markers", [("writer",), ("prose-writer",), ("writer", "prose-writer"),
                                     ("chain.note",), ("exclude_family",)])
def test_old_roles_grant_nothing(home: Path, markers: tuple[str, ...]) -> None:
    for marker in markers:
        (home / WORK / marker).touch()
    denied(home)


@pytest.mark.parametrize("path", [WORK / "STATUS", CENTRAL / "STATUS", WORK / "writer", CENTRAL / "prose-writer"])
def test_dangling_marker(home: Path, path: Path) -> None:
    (home / path).symlink_to("missing")
    denied(home)


@pytest.mark.parametrize("path", [WORK, CENTRAL, WORK / "exit.code", WORK / "started.at", WORK / "lane.conf"])
def test_missing_state(home: Path, path: Path) -> None:
    (home / path).rename(home / "missing")
    denied(home)


@pytest.mark.parametrize("path", [WORK, CENTRAL, LEDGER / "attempts"])
def test_unsearchable_state(home: Path, path: Path) -> None:
    (home / LEDGER / "attempts/SAMPLE.prompt.md").write_text("old input\n")
    denied(home, sealed=home / path)


@pytest.mark.parametrize(("path", "value"), [
    (WORK / "lane.conf", f"{SONNET} high"), (WORK / "lane.conf", f"{ASTRA} max"),
    (WORK / "lane.conf", f"{ASTRA} high {NEON} xhigh"), (WORK / "exit.code", "0"), (WORK / "exit.code", "143"),
    (WORK / "STATUS.prev-test", "blocked: stop"), (CENTRAL / "STATUS.prev-test", "done"),
    (LEDGER / "lane_status.state", "SAMPLE blocked: stop"), (LEDGER / "lane_status.state2", "SAMPLE 42"),
    (LEDGER / "attempts/SAMPLE.prompt.md", "old input"),
])
def test_previous_state_is_not_authorization(home: Path, path: Path, value: str) -> None:
    (home / path).write_text(value + "\n")
    denied(home)


@pytest.mark.parametrize("args", [
    (), ("",), ("", "", "", ""), ("SAMPLE", ASTRA, "high"),
    *((name, *DIRECT[2:]) for name in (".", "..", "-option", "unsafe/name", "bad name", "SAMPLE-ver")),
    ("SAMPLE", SONNET, "high", NOTE), ("SAMPLE", "openai/gpt-6.2-sol", "high", NOTE),
    ("SAMPLE", ASTRA, "none", NOTE), ("SAMPLE", ASTRA, "high", "/home/user/missing"),
    (*DIRECT[1:], NEON), (*DIRECT[1:], NEON, "xhigh"), (*DIRECT[1:], NEON, "xhigh", "extra"),
])
def test_malformed_or_legacy_request(home: Path, args: tuple[str, ...]) -> None:
    denied(home, ("remote_resume", *args))


def test_bad_host(home: Path) -> None:
    (home / "host").write_text("-option")
    denied(home)


def test_legacy_grant_does_not_authorize_an_old_hold_note(home: Path) -> None:
    note = LEDGER / "briefs/RESUME-SAMPLE-holds-auto.md"
    (home / note).write_text("synthetic hold note\n")
    (home / LEDGER / "resume-requests/old.json").write_text(
        f'{{"lane":"SAMPLE","model":"{ASTRA}","note":"/home/user/{note}","max_wait":0}}\n'
    )
    denied(home, (*DIRECT[:-1], f"/home/user/{note}"))


@pytest.mark.parametrize("held", [False, True])
@pytest.mark.parametrize("argv", [IDLE, ("resume_when_idle",), ("resume_when_idle", "..", NOTE)])
def test_idle_never_polls_or_clears_a_hold(home: Path, argv: tuple[str, ...], held: bool) -> None:
    if held:
        (home / CENTRAL / "STATUS").write_text("blocked: pending\n")
    denied(home, argv)


@pytest.mark.parametrize("name", [".", "..", "-option", "bad/name", "two words"])
def test_guard_ignores_unsafe_names(home: Path, name: str) -> None:
    (home / "name").write_text(name)
    result, events = run(home, ("writer_gemini_guard",))
    assert result.returncode == 0 and events == ["scan", "tick"]
    assert "stopped" not in result.stdout + result.stderr


def check_exit_caller(home: Path) -> None:
    result, events = run(home, ("lane_exit_watch",))
    assert result.returncode == 0
    assert events[:3] == ["jobs", "empty", "statuses"]
    assert events[3:] in (["retry:1", "tick"], ["retry:2", "tick"])
    assert (home / LEDGER / "lane_exit.state").read_bytes() == b""
    assert (home / LEDGER / "lane_exit.failed").read_bytes() == b"SAMPLE 42\n"


def test_exit_caller_withholds_success_for_an_unmarked_stop(home: Path) -> None:
    check_exit_caller(home)


@pytest.mark.parametrize(("fault", "stop"), [("failed-scan", False), ("failed-stop", True), ("", True)])
def test_guard_reports_the_stop_without_reissuing_work(home: Path, fault: str, stop: bool) -> None:
    (home / LEDGER / "lane_status.state").write_text("SAMPLE blocked\n")
    (home / WORK / "writer").touch()
    (home / WORK / "lane.conf").write_text(f"{SONNET} high\n")
    (home / WORK / "exit.code").unlink()
    if fault:
        (home / fault).touch()
    guard, events = run(home, ("writer_gemini_guard",))
    assert guard.returncode == 0
    assert events == (["scan", "stop", "tick"] if stop else ["scan", "tick"])
    assert ("stopped SAMPLE" in guard.stdout + guard.stderr) == (not fault)
    if fault:
        assert "failed" in guard.stderr
        return
    (home / WORK / "exit.code").write_text("1\n")
    check_exit_caller(home)
