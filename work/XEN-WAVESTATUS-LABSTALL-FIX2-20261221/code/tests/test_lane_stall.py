import datetime
import json
import os
import stat
import sys

import pytest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import lane_stall  # noqa: E402
import wave_status  # noqa: E402
from test_wave_status import LEADS, make_base, make_lane  # noqa: E402

NOW = 1_800_000_000.0
SPINNER = {"type": "extension_ui_request", "id": "u1", "method": "setStatus", "statusKey": "memory", "statusText": "*"}
HTTP_404 = {"errorMessage": "404 Not Found: text that must not be printed",
            "providerDiagnostic": {"category": "unknown", "httpStatus": 404},
            "diagnostics": [{"type": "provider_retry_failure", "details": {"kind": "http-status", "statusCode": 404}}]}
REFUSAL = {"errorMessage": "flagged: text that must not be printed", "stopDetails": {"type": "refusal"},
           "diagnostics": [{"type": "provider_retry_failure", "details": {"kind": "unknown"}}]}
GEMINI = {"provider": "ai-gateway", "model": "gemini/gemini-4-neon"}
XL008_TURN_ENDED = "XW-STALL XL-008 11 turn-ended model=ai-gateway/gemini/gemini-4-neon stop=stop state=done"
# ssh joins its arguments into one command line for the remote shell, so the fake runs them through sh -c too.
FAKE_SSH = "#!/bin/sh\necho call >> '%s'\nwhile [ \"$1\" != python3 ]; do shift; done\nexec sh -c \"$*\"\n"


def assistant(stop, provider="anthropic", model="claude-opus-5-5", tool=False, **fields):
    content = [{"type": "toolCall", "id": "c1", "name": "bash"}] if tool else [{"type": "text", "text": "I won't."}]
    return {"type": "message_end", "message": {"role": "assistant", "provider": provider, "model": model,
                                               "stopReason": stop, "content": content, **fields}}


def lifecycle(state, background=(), observed=None):
    event = {"type": "session_lifecycle",
             "lifecycle": {"state": state, "waitingOn": {"children": 0, "background": list(background), "human": []}}}
    if observed is not None:
        event["lifecycle"]["observedAt"] = datetime.datetime.fromtimestamp(observed, datetime.UTC).isoformat()
    return event


TURN_ENDED = [assistant("toolUse", tool=True, **GEMINI), {"type": "tool_execution_start", "toolCallId": "c1"},
              assistant("stop", **GEMINI), {"type": "agent_settled"}, lifecycle("done"), SPINNER]
TWO_ERRORS = [assistant("toolUse", tool=True), assistant("error", **HTTP_404), assistant("error", **HTTP_404),
              lifecycle("failed")]


@pytest.fixture
def env(tmp_path):
    (tmp_path / "wave").mkdir()
    (tmp_path / "wave" / "chunks.tsv").write_text("chunk id\ttree\tclass\tfiles and line ranges\tfunctions\n")
    (tmp_path / "runs").mkdir()
    return tmp_path


def run(env, capsys, now, *extra):
    rc = wave_status.main(["--lanes-root", str(env / "runs"), "--base", str(env / "wave"), "--state",
                           str(env / "state.json"), "--agent-lanes", str(env / "lanes"), "--now", str(now)] + list(extra))
    assert rc == 0
    return capsys.readouterr().out.splitlines()


def log(lane_dir, events, mtime):
    path = lane_dir / "out.jsonl"
    with open(path, "a") as f:
        f.writelines((e if isinstance(e, str) else json.dumps(e)) + "\n" for e in events)
    os.utime(path, (mtime, mtime))
    return lane_dir


def agent_lane(env, name, events, mtime, status=None, ended=False):
    d = env / "lanes" / name
    d.mkdir(parents=True)
    (d / "started.at").write_text("2026-12-21T09:00:00Z\n")
    if ended:
        (d / "ended.at").write_text("2026-12-21T10:00:00Z\n")
    if status is not None:
        (env / "runs" / name).mkdir()
        (env / "runs" / name / "STATUS").write_text(status + "\n")
    return log(d, events, mtime)


def test_lane_quiet_for_20_minutes_in_a_tool_call_is_not_reported(env, capsys):
    agent_lane(env, "XL-001", [assistant("stop"), assistant("toolUse", tool=True),
                               {"type": "tool_execution_start", "toolCallId": "c1"}], NOW - 20 * 60)
    assert run(env, capsys, NOW) == []


def test_lane_without_activity_for_25_minutes_is_reported(env, capsys):
    agent_lane(env, "XL-006", TWO_ERRORS, NOW - 26 * 60)
    agent_lane(env, "XL-007", TWO_ERRORS, NOW - 24 * 60)
    assert run(env, capsys, NOW) == ["XW-STALL XL-006 26 no-activity model=anthropic/claude-opus-5-5 stop=error state=failed"]


def test_turn_ended_without_status_is_reported_after_10_minutes(env, capsys):
    agent_lane(env, "XL-008", TURN_ENDED, NOW - 11 * 60)
    agent_lane(env, "XL-011", TURN_ENDED, NOW - 9 * 60)
    assert run(env, capsys, NOW) == [XL008_TURN_ENDED]


def test_writer_lane_whose_last_three_turns_failed_is_reported_with_the_error_kind(env, capsys):
    events = [assistant("toolUse", tool=True)] + [assistant("error", provider="ai-gateway-anthropic", **HTTP_404)] * 2
    events += [assistant("error", provider="ai-gateway-anthropic", **REFUSAL), lifecycle("failed")]
    agent_lane(env, "XEN-LABKIT-FIX2-20261221", events, NOW - 12 * 60)
    assert run(env, capsys, NOW) == ["XW-STALL XEN-LABKIT-FIX2-20261221 12 errors model=ai-gateway-anthropic/claude-opus-5-5 "
                                     "stop=error state=failed error=http-404,refusal"]


def test_lane_with_status_done_or_blocked_is_not_reported(env, capsys):
    agent_lane(env, "XL-003", TURN_ENDED, NOW - 60 * 60, status="done: 3 reproduced")
    agent_lane(env, "XL-005", TURN_ENDED, NOW - 60 * 60, status="blocked: needs bare-metal Intel")
    assert run(env, capsys, NOW) == []


def test_lane_with_ended_at_is_not_reported(env, capsys):
    agent_lane(env, "XL-004", TURN_ENDED, NOW - 60 * 60, ended=True)
    assert run(env, capsys, NOW) == []


def test_stall_is_reported_once(env, capsys):
    agent_lane(env, "XL-008", TURN_ENDED, NOW - 11 * 60)
    assert run(env, capsys, NOW) == [XL008_TURN_ENDED]
    assert run(env, capsys, NOW + 30 * 60) == []


def test_lane_is_reported_again_after_progress_and_a_new_stall(env, capsys):
    lane = agent_lane(env, "XL-008", TURN_ENDED, NOW - 11 * 60)
    assert run(env, capsys, NOW) == [XL008_TURN_ENDED]
    log(lane, ['>> {"id": "nudge1", "type": "prompt"}', assistant("stop", **GEMINI), lifecycle("done")], NOW + 60)
    assert run(env, capsys, NOW + 120) == []
    assert run(env, capsys, NOW + 60 + 11 * 60) == [XL008_TURN_ENDED]


def test_status_spinner_lines_do_not_count_as_activity(env, capsys):
    lane = agent_lane(env, "XL-008", TURN_ENDED, NOW)
    assert run(env, capsys, NOW) == []
    log(lane, [SPINNER] * 200, NOW + 11 * 60)
    assert run(env, capsys, NOW + 11 * 60) == [XL008_TURN_ENDED]


def test_lane_waiting_on_its_own_monitor_is_reported_only_after_60_minutes(env, capsys):
    monitor = {"source": "terminal-monitors", "activeCount": 1, "items": [{"id": "mon_1", "label": "build"}]}
    agent_lane(env, "XL-009", [assistant("stop"), lifecycle("waiting_background", [monitor])], NOW - 15 * 60)
    assert run(env, capsys, NOW) == []
    assert run(env, capsys, NOW + 40 * 60) == []
    assert run(env, capsys, NOW + 46 * 60) == [
        "XW-STALL XL-009 61 no-activity model=anthropic/claude-opus-5-5 stop=stop state=waiting_background"]


def test_finder_lanes_are_left_to_nostatus_but_their_reruns_and_scoring_lanes_are_watched(env, capsys):
    agent_lane(env, "XF44-0001", TURN_ENDED, NOW - 60 * 60)
    agent_lane(env, "XF44-0001-R", TURN_ENDED, NOW - 11 * 60)
    agent_lane(env, "XFC-SCORE-20261220", TURN_ENDED, NOW - 11 * 60)
    assert run(env, capsys, NOW) == [XL008_TURN_ENDED.replace("XL-008", "XF44-0001-R"),
                                     XL008_TURN_ENDED.replace("XL-008", "XFC-SCORE-20261220")]


def test_state_file_without_a_stalls_key_keeps_its_keys(env, capsys):
    old = {"lanes": {"XF44-0001": {"first_seen": 1.0, "gate": [0, 0, 0], "leads": [], "malformed": [],
                                  "nostatus": False}}, "progress_at": 0, "final_done": False}
    (env / "state.json").write_text(json.dumps(old))
    agent_lane(env, "XL-008", TURN_ENDED, NOW - 11 * 60)
    assert run(env, capsys, NOW) == [XL008_TURN_ENDED]
    saved = json.loads((env / "state.json").read_text())
    assert {k: saved[k] for k in old} == old
    assert set(saved) == set(old) | {"stalls"}


def test_remote_mode_reads_the_status_of_watched_lanes_in_its_one_ssh_call(env, capsys, monkeypatch):
    calls = env / "calls"
    fake = env / "fake-ssh"
    fake.write_text(FAKE_SSH % calls)
    fake.chmod(fake.stat().st_mode | stat.S_IXUSR)
    monkeypatch.setenv("XW_SSH", str(fake))
    agent_lane(env, "XL-003", TURN_ENDED, NOW - 60 * 60, status="done: 3 reproduced")
    agent_lane(env, "XL-008", TURN_ENDED, NOW - 11 * 60)
    assert run(env, capsys, NOW, "--remote", "lab") == [XL008_TURN_ENDED]
    assert calls.read_text().count("call") == 1


# Shapes copied from live out.jsonl error turns (message text left out).
EMPTY_REPLY = {"providerDiagnostic": None, "stopDetails": None, "rawStopReason": "end_turn",
               "diagnostics": [{"type": "empty_assistant_response_recovery", "details": {"retries": 1}}]}
CONTENT_FILTER = {"providerDiagnostic": None, "stopDetails": None, "diagnostics": [], "rawStopReason": "content_filter"}
LIVE_REFUSAL = {"stopDetails": {"type": "refusal"}, "rawStopReason": "refusal",
                "diagnostics": [{"type": "provider_retry_failure", "details": {"kind": "unknown"}}]}
FINDER_LINES = ["XW-LEAD XF44-0001 X44-0001-01 xen/common/a.c:12", "XW-LEAD XF44-0001 X44-0001-02 xen/common/a.c:30",
                "XW-PROGRESS finished=1/1 leads=2 gatefail=0"]
BAD_FIELDS = [{"type": "session_lifecycle", "lifecycle": "running"},
              assistant("error", providerDiagnostic="bad"),
              assistant("error", diagnostics=[{"details": "bad"}], providerDiagnostic={"httpStatus": None}),
              assistant("error", stopDetails="bad"),
              assistant("stop", provider=123, model=["x"]),
              {"type": "message_end", "message": {"role": "assistant", "stopReason": "stop", "content": 5}},
              {"type": "message_end", "message": ["not", "an", "object"]},
              {"type": "message_end", "message": {"role": "assistant", "timing": {"endedAt": "soon"}}},
              {"type": "session_lifecycle", "lifecycle": {"state": "done", "observedAt": 17}},
              ["a", "list"], 42]


@pytest.fixture
def finder(env):
    make_base(env, ["X44-0001"])
    make_lane(env / "runs", "XF44-0001", findings=LEADS)
    return env


@pytest.mark.parametrize("bad", BAD_FIELDS, ids=range(len(BAD_FIELDS)))
def test_unexpected_field_types_in_out_jsonl_keep_finder_lines(finder, capsys, bad):
    agent_lane(finder, "XL-001", [assistant("error", **HTTP_404)] * 2 + [bad], NOW - 30 * 60)
    out = run(finder, capsys, NOW)
    assert out[:3] == FINDER_LINES
    assert [line.split()[1] for line in out[3:]] == ["XL-001"]
    assert run(finder, capsys, NOW + 60) == []


def test_unreadable_out_jsonl_skips_only_that_lane(finder, capsys):
    agent_lane(finder, "XL-001", TURN_ENDED, NOW - 11 * 60)
    (finder / "lanes" / "XL-001" / "out.jsonl").unlink()
    (finder / "lanes" / "XL-001" / "out.jsonl").mkdir()
    agent_lane(finder, "XL-008", TURN_ENDED, NOW - 11 * 60)
    assert run(finder, capsys, NOW) == FINDER_LINES + [XL008_TURN_ENDED]


def test_agent_dir_that_cannot_be_listed_keeps_finder_lines(finder, capsys):
    (finder / "lanes").write_text("not a dir\n")
    assert run(finder, capsys, NOW) == FINDER_LINES


def test_unreadable_status_counts_as_missing(finder, capsys):
    agent_lane(finder, "XL-008", TURN_ENDED, NOW - 11 * 60)
    (finder / "runs" / "XL-008" / "STATUS").mkdir(parents=True)
    assert run(finder, capsys, NOW) == FINDER_LINES + [XL008_TURN_ENDED]


@pytest.mark.parametrize("stalls", ["corrupt", {"XL-008": "x"}, {"XL-008": {"pos": 1}},
                                    {"XL-008": {"pos": 1, "at": "x", "reported": True, "seen": {}}},
                                    {"XL-008": {"pos": 1, "at": 1.0, "seen": {"end": None}}}])
def test_malformed_stalls_state_is_replaced(finder, capsys, stalls):
    (finder / "state.json").write_text(json.dumps({"lanes": {}, "progress_at": 0, "final_done": False,
                                                   "stalls": stalls}))
    agent_lane(finder, "XL-008", TURN_ENDED, NOW - 11 * 60)
    assert run(finder, capsys, NOW) == FINDER_LINES + [XL008_TURN_ENDED]


def test_stall_check_failure_keeps_finder_lines_and_their_state(finder, capsys, monkeypatch):
    def broken(*args):
        raise RuntimeError("stall check bug")
    monkeypatch.setattr(lane_stall, "stalls", broken)
    assert run(finder, capsys, NOW) == FINDER_LINES
    assert json.loads((finder / "state.json").read_text())["lanes"]["XF44-0001"]["leads"] == ["X44-0001-01",
                                                                                            "X44-0001-02"]
    assert run(finder, capsys, NOW + 60) == []


@pytest.mark.parametrize("fields, kind", [(HTTP_404, "http-404"), (LIVE_REFUSAL, "refusal"),
                                          (EMPTY_REPLY, "empty_assistant_response_recovery"),
                                          (CONTENT_FILTER, "content_filter"), ({}, "unknown"),
                                          ({"rawStopReason": "stop", "diagnostics": "bad"}, "unknown")])
def test_error_kind_uses_structured_fields(fields, kind):
    assert lane_stall.error_kind(assistant("error", **fields)["message"]) == kind


def test_errors_line_names_empty_reply_and_content_filter(env, capsys):
    events = [assistant("error", **EMPTY_REPLY), assistant("error", **EMPTY_REPLY),
              assistant("error", provider="ai-gateway", model="gemini/gemini-4-neon", **CONTENT_FILTER),
              lifecycle("failed")]
    agent_lane(env, "XL-016", events, NOW - 13 * 60)
    out = run(env, capsys, NOW)
    assert out == ["XW-STALL XL-016 13 errors model=ai-gateway/gemini/gemini-4-neon stop=error state=failed "
                   "error=empty_assistant_response_recovery,content_filter"]
    assert "printed" not in out[0]


def test_lane_woken_into_a_new_turn_is_not_turn_ended(env, capsys):
    woken = TURN_ENDED + ['>> {"id": "nudge1", "type": "prompt"}', lifecycle("running"), {"type": "agent_start"},
                          {"type": "turn_start"}, {"type": "message_end", "message": {"role": "user"}},
                          {"type": "provider_wait", "silentSince": 1797856314234}]
    agent_lane(env, "XL-030", woken, NOW - 11 * 60)
    assert run(env, capsys, NOW) == []
    assert run(env, capsys, NOW + 15 * 60) == [
        "XW-STALL XL-030 26 no-activity model=ai-gateway/gemini/gemini-4-neon stop=stop state=running"]


def test_idle_housekeeping_lines_neither_hide_nor_repeat_a_stall(env, capsys):
    memory = {"type": "entry_appended", "entry": {"type": "custom", "customType": "senpi-memory.reflection-completion",
                                                  "data": {}, "timestamp": "2026-12-21T13:26:00Z"}}
    lane = agent_lane(env, "XL-019", TURN_ENDED, NOW - 5 * 60)
    assert run(env, capsys, NOW) == []
    log(lane, [{"type": "loaded_surfaces_changed"}] * 3, NOW + 3 * 60)
    assert run(env, capsys, NOW + 6 * 60) == [XL008_TURN_ENDED.replace("XL-008", "XL-019")]
    log(lane, [memory, SPINNER], NOW + 8 * 60)
    assert run(env, capsys, NOW + 30 * 60) == []


def test_cold_start_on_a_spinning_lane_counts_from_the_last_event_time(env, capsys):
    agent_lane(env, "XL-001", TURN_ENDED[:-2] + [lifecycle("failed", observed=NOW - 30 * 60)] + [SPINNER] * 50, NOW)
    assert run(env, capsys, NOW) == [
        "XW-STALL XL-001 30 turn-ended model=ai-gateway/gemini/gemini-4-neon stop=stop state=failed"]


def test_event_time_is_never_later_than_the_file(env, capsys):
    agent_lane(env, "XL-008", TURN_ENDED[:-2] + [lifecycle("done", observed=NOW + 3600)], NOW - 11 * 60)
    assert run(env, capsys, NOW) == [XL008_TURN_ENDED]


def test_spinners_beyond_the_tail_keep_the_stall_and_its_fields(env, capsys):
    spinners = [SPINNER] * ((lane_stall.TAIL_BYTES // len(json.dumps(SPINNER))) + 100)
    quiet = agent_lane(env, "XL-012", TURN_ENDED, NOW - 5 * 60)
    stalled = agent_lane(env, "XL-008", TURN_ENDED, NOW - 11 * 60)
    assert run(env, capsys, NOW) == [XL008_TURN_ENDED]
    log(quiet, spinners, NOW + 10 * 60)
    log(stalled, spinners, NOW + 10 * 60)
    assert lane_stall.read_tail(str(stalled / "out.jsonl"))["pos"] is None
    assert run(env, capsys, NOW + 10 * 60) == [XL008_TURN_ENDED.replace("XL-008 11", "XL-012 15")]
    assert run(env, capsys, NOW + 60 * 60) == []


def test_empty_status_counts_as_missing(env, capsys):
    agent_lane(env, "XL-008", TURN_ENDED, NOW - 11 * 60, status="")
    assert run(env, capsys, NOW) == [XL008_TURN_ENDED]


def test_remote_mode_quotes_a_lanes_root_with_a_space(env, capsys, monkeypatch):
    calls = env / "calls"
    fake = env / "fake-ssh"
    fake.write_text(FAKE_SSH % calls)
    fake.chmod(fake.stat().st_mode | stat.S_IXUSR)
    monkeypatch.setenv("XW_SSH", str(fake))
    (env / "runs").rename(env / "lab runs")
    agent_lane(env, "XL-003", [], NOW - 60 * 60)
    (env / "lab runs" / "XL-003").mkdir()
    (env / "lab runs" / "XL-003" / "STATUS").write_text("done: 3 reproduced\n")
    rc = wave_status.main(["--lanes-root", str(env / "lab runs"), "--base", str(env / "wave"), "--state",
                           str(env / "state.json"), "--agent-lanes", str(env / "lanes"), "--now", str(NOW),
                           "--remote", "lab"])
    assert rc == 0 and capsys.readouterr().out == ""
