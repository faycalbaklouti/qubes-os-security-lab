"""Stall check that wave_status.py runs for every lane on the lane host; it prints the XW-STALL lines.

A lane is watched while its agent dir A/<lane> has started.at and no ended.at and its STATUS on the lab host
doesn't start with done or blocked. Activity is any line appended to A/<lane>/out.jsonl except what an idle
session writes on its own: the status spinners (extension_ui_request setStatus, setWidget and notify, which
run_lane_rpc.py doesn't count either), loaded_surfaces_changed and the senpi-memory.* entries (memory reflection
can finish 20 minutes into an idle stall). Only the last 4 MiB of out.jsonl are read.

  XW-STALL <lane> <minutes> <reason> model=<provider/model> stop=<stopReason> state=<lifecycle state>[ error=<kinds>]

<minutes> counts from the last activity. Its time is the line's own timestamp when it is a session_lifecycle
(lifecycle.observedAt) or message_end (message.timing.endedAt) line, which is how an idle session's tail ends;
for any other line it is the file's mtime when a run first sees that line.
model and stop belong to the last assistant message, state is the session's last lifecycle state, and each is
"-" when the tail doesn't have it. No message text is printed. <reason> is one of:

  errors       the last three assistant messages ended in an error, the session has settled and there was no
               activity for 10 min; error= names their kinds: http-<status>, else the first structured kind of
               stopDetails.type (refusal), providerDiagnostic.category (network), diagnostics[].details.kind,
               diagnostics[].type (empty_assistant_response_recovery) or rawStopReason (content_filter),
               else unknown
  turn-ended   the last assistant message ended the turn (no error, no tool call in or after it), the session
               has settled, the lane has no STATUS (or an empty one) and there was no activity for 10 min
  no-activity  no activity for 25 min, or 60 min in state waiting_background

A session has settled when its state is neither running (a new turn is under way, for example waiting on the
model after a nudge) nor waiting_background (it ended its turn to wait on its own monitor, background command or
cell). run_lane_rpc.py nudges a waiting session after 30 min of quiet, so a healthy wait shows activity before 60
min; a silent tool call in state running is still reported after 25 min.

Each stall is reported once; a lane is reported again only after new activity and a new stall. state["stalls"]
keeps, per watched lane, where its last activity ends in out.jsonl ("pos"), when it happened ("at"), whether its
stall was reported and what the tail said about it ("seen"), so a later run whose 4 MiB hold only spinners still
prints the right reason and fields. An entry that isn't in that form is replaced.
"""
import datetime
import json
import math
import os
import re
import sys

STALL_SECONDS = 25 * 60
WAIT_SECONDS = 60 * 60
IDLE_SECONDS = 10 * 60
TAIL_BYTES = 4 << 20
UI_NOISE = ("setStatus", "setWidget", "notify")
PARSED = (b'"extension_ui_request"', b'"message_end"', b'"session_lifecycle"', b'"tool_execution_start"',
          b'"loaded_surfaces_changed"', b'"senpi-memory.')
NORMAL_STOPS = ("end_turn", "stop", "STOP", "tool_use", "toolUse")
GENERIC_KINDS = ("unknown", "http-status", "provider_retry_failure")


def field(obj, *keys):
    """obj[key][key]...; None where a key is missing or a level is not a JSON object."""
    for key in keys:
        if not isinstance(obj, dict):
            return None
        obj = obj.get(key)
    return obj


def objects(value):
    """The JSON objects in a list; none when value is not a list."""
    return [v for v in value if isinstance(v, dict)] if isinstance(value, list) else []


def running_lanes(root):
    """Lane dirs under root with started.at and no ended.at; none when root can't be listed (on the lab host)."""
    try:
        names = os.listdir(root)
    except OSError:
        return []
    return sorted(n for n in names if os.path.isfile(os.path.join(root, n, "started.at"))
                  and not os.path.exists(os.path.join(root, n, "ended.at")))


def housekeeping(kind, event):
    """Lines an idle session writes on its own, which are not activity."""
    return ((kind == "extension_ui_request" and field(event, "method") in UI_NOISE)
            or kind == "loaded_surfaces_changed"
            or (kind == "entry_appended" and str(field(event, "entry", "customType")).startswith("senpi-memory.")))


def event_time(kind, event):
    """When a session_lifecycle or message_end line was written, from its own timestamp; None for other lines."""
    if kind == "message_end":
        ended = field(event, "message", "timing", "endedAt")
        return ended / 1000 if isinstance(ended, (int, float)) and math.isfinite(ended) else None
    try:
        return datetime.datetime.fromisoformat(field(event, "lifecycle", "observedAt")).timestamp()
    except (TypeError, ValueError, OverflowError):
        return None


def read_tail(path):
    """From the last TAIL_BYTES of out.jsonl: where the last activity line ends and its timestamp, the last
    lifecycle state, the last three assistant messages and whether a tool started after the last of them."""
    with open(path, "rb") as f:
        st = os.fstat(f.fileno())
        start = max(0, st.st_size - TAIL_BYTES)
        f.seek(start)
        lines = f.read(st.st_size - start).split(b"\n")
    tail = {"mtime": st.st_mtime, "pos": None, "at": None, "state": None, "assistant": [], "tool_after": False}
    pos = start
    for n, line in enumerate(lines[:-1]):  # the last piece is empty or a line still being written
        pos += len(line) + 1
        if (n == 0 and start) or not line.strip():  # a tail starts inside a line
            continue
        event = None
        if any(key in line for key in PARSED):
            try:
                event = json.loads(line)
            except (ValueError, RecursionError):
                pass
        kind = field(event, "type")
        if housekeeping(kind, event):
            continue
        tail["pos"], tail["at"] = pos, event_time(kind, event)
        message = field(event, "message") if kind == "message_end" else None
        if kind == "session_lifecycle":
            tail["state"] = field(event, "lifecycle", "state")
        elif isinstance(message, dict) and message.get("role") == "assistant":
            tail["assistant"] = tail["assistant"][-2:] + [message]
            tail["tool_after"] = False
        elif kind == "tool_execution_start":
            tail["tool_after"] = True
    return tail


def token(value):
    """A transcript field as one word of an XW- line: characters outside [A-Za-z0-9._:/+-] become _, unset is -."""
    return re.sub(r"[^A-Za-z0-9._:/+-]", "_", str(value))[:60] if value else "-"


def error_kind(message):
    """http-<status>, else the first structured error kind that says more than unknown; never the message text."""
    diagnostics = objects(message.get("diagnostics"))
    code = field(message, "providerDiagnostic", "httpStatus") or next(
        filter(None, (field(d, "details", "statusCode") for d in diagnostics)), None)
    if code:
        return token(f"http-{code}")
    raw_stop = message.get("rawStopReason")
    kinds = [field(message, "stopDetails", "type"), field(message, "providerDiagnostic", "category")]
    kinds += [field(d, "details", "kind") for d in diagnostics] + [d.get("type") for d in diagnostics]
    kinds.append(None if raw_stop in NORMAL_STOPS else raw_stop)
    return token(next((k for k in kinds if k and k not in GENERIC_KINDS), "unknown"))


def summary(tail):
    """What the tail says about the session, as words of an XW- line: the stall it may be in (end: errors, turn
    or empty), the error kinds and the model, stop and state fields."""
    messages = tail["assistant"]
    last = messages[-1] if messages else {}
    tool_call = tail["tool_after"] or any(c.get("type") == "toolCall" for c in objects(last.get("content")))
    settled = not tool_call and tail["state"] not in ("running", "waiting_background")
    end, errors = "", ""
    if settled and len(messages) == 3 and all(m.get("stopReason") == "error" for m in messages):
        end, errors = "errors", ",".join(dict.fromkeys(error_kind(m) for m in messages))
    elif settled and last and last.get("stopReason") != "error":
        end = "turn"
    model = "/".join(str(v) for v in (last.get("provider"), last.get("model")) if v)
    return {"end": end, "errors": errors, "model": token(model), "stop": token(last.get("stopReason")),
            "state": token(tail["state"])}


def stalls(root, status, state, now):
    """XW-STALL lines for the lanes in status ({lane: first line of its STATUS, or None}); updates state["stalls"]."""
    out, watched = [], {}
    known = state.get("stalls") if isinstance(state.get("stalls"), dict) else {}
    for name in sorted(status):
        if (status[name] or "").lower().startswith(("done", "blocked")):
            continue
        try:
            tail = read_tail(os.path.join(root, name, "out.jsonl"))
        except FileNotFoundError:
            continue
        except OSError as e:
            print(f"lane_stall: {name}: cannot read out.jsonl: {e.strerror or e}", file=sys.stderr)
            continue
        lane = known.get(name)
        seen = field(lane, "seen")
        if (not isinstance(field(lane, "at"), (int, float)) or not isinstance(seen, dict)
                or not all(isinstance(seen.get(k), str) for k in ("end", "errors", "model", "stop", "state"))
                or tail["pos"] not in (None, lane.get("pos"))):
            at = tail["mtime"] if tail["at"] is None else min(tail["at"], tail["mtime"])
            lane = {"pos": tail["pos"], "at": at, "reported": False, "seen": summary(tail)}
        watched[name] = lane
        seen, quiet = lane["seen"], now - lane["at"]
        if seen["end"] == "errors" and quiet >= IDLE_SECONDS:
            reason, errors = "errors", f" error={seen['errors']}"
        elif seen["end"] == "turn" and not status[name] and quiet >= IDLE_SECONDS:
            reason, errors = "turn-ended", ""
        elif quiet >= (WAIT_SECONDS if seen["state"] == "waiting_background" else STALL_SECONDS):
            reason, errors = "no-activity", ""
        else:
            continue
        if not lane.get("reported"):
            out.append(f"XW-STALL {name} {int(quiet // 60)} {reason} model={seen['model']} "
                       f"stop={seen['stop']} state={seen['state']}{errors}")
            lane["reported"] = True
    state["stalls"] = watched
    return out
