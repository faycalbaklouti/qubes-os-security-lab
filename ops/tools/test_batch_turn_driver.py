import json
from pathlib import Path
import pytest

import batch_turn_driver as btd


class FakeBatchAPI:
    def __init__(self, script_by_round: list[dict]):
        self.script = script_by_round
        self.created: list[list[dict]] = []
        self.status_polls = 0

    def create(self, requests: list[dict]) -> dict:
        idx = len(self.created)
        self.created.append(requests)
        return {"id": f"batch_{idx + 1}", "processing_status": "in_progress"}

    def status(self, batch_id: str) -> dict:
        self.status_polls += 1
        return {"id": batch_id, "processing_status": "ended"}

    def results(self, batch_id: str) -> list[dict]:
        idx = int(batch_id.split("_")[1]) - 1
        out = []
        for req in self.created[idx]:
            cid = req["custom_id"]
            handler = self.script[idx][cid]
            out.append(handler(req))
        return out


def test_multiturn_lockstep_tool_use_and_resume(tmp_path: Path) -> None:
    src = tmp_path / "src"
    src.mkdir()
    (src / "sample.c").write_text("int foo(void) {\n    return 42;\n}\n")

    manifest = [
        {"lane_id": "L1", "cwd": str(src), "prompt": "Read sample.c and report return value.", "read_only": True},
        {"lane_id": "L2", "cwd": str(src), "prompt": "Write result.txt with OK.", "read_only": False},
    ]

    def r1_l1(req):
        return {
            "custom_id": req["custom_id"],
            "result": {
                "type": "succeeded",
                "message": {
                    "stop_reason": "tool_use",
                    "usage": {"input_tokens": 100, "output_tokens": 30},
                    "content": [
                        {"type": "tool_use", "id": "tu_1", "name": "read_file", "input": {"path": "sample.c"}},
                    ],
                },
            },
        }

    def r1_l2(req):
        return {
            "custom_id": req["custom_id"],
            "result": {
                "type": "succeeded",
                "message": {
                    "stop_reason": "tool_use",
                    "usage": {"input_tokens": 110, "output_tokens": 35},
                    "content": [
                        {"type": "tool_use", "id": "tu_2", "name": "write_file", "input": {"path": "result.txt", "content": "OK"}},
                    ],
                },
            },
        }

    def r2_l1(req):
        last_user = req["params"]["messages"][-1]["content"]
        assert any("return 42;" in b["content"] and not b["is_error"] for b in last_user)
        return {
            "custom_id": req["custom_id"],
            "result": {
                "type": "succeeded",
                "message": {
                    "stop_reason": "end_turn",
                    "usage": {"input_tokens": 140, "output_tokens": 20, "cache_read_input_tokens": 90},
                    "content": [{"type": "text", "text": "Returns 42."}],
                },
            },
        }

    def r2_l2(req):
        last_user = req["params"]["messages"][-1]["content"]
        assert any("Wrote 2 chars" in b["content"] and not b["is_error"] for b in last_user)
        return {
            "custom_id": req["custom_id"],
            "result": {
                "type": "succeeded",
                "message": {
                    "stop_reason": "end_turn",
                    "usage": {"input_tokens": 150, "output_tokens": 15},
                    "content": [{"type": "text", "text": "Done writing result.txt."}],
                },
            },
        }

    api = FakeBatchAPI([{"lane-0000": r1_l1, "lane-0001": r1_l2}, {"lane-0000": r2_l1, "lane-0001": r2_l2}])
    work = tmp_path / "work"
    state = btd.run_wave(manifest, work, api, poll_sec=0, sleep_fn=lambda _: None)

    assert len(api.created) == 2
    assert state["lanes"]["L1"]["status"] == "done"
    assert state["lanes"]["L2"]["status"] == "done"
    assert (work / "L1" / "FINAL.md").read_text().strip() == "Returns 42."
    assert (work / "L2" / "result.txt").read_text() == "OK"
    assert state["lanes"]["L1"]["usage"]["cache_read_input_tokens"] == 90

    state2 = btd.run_wave(manifest, work, api, poll_sec=0, sleep_fn=lambda _: None)
    assert len(api.created) == 2
    assert state2["lanes"]["L1"]["status"] == "done"


def test_read_only_and_out_dir_sandbox_enforced(tmp_path: Path) -> None:
    lane_ro = {"cwd": str(tmp_path), "out_dir": str(tmp_path / "out"), "read_only": True}
    txt, err = btd.execute_tool(lane_ro, "write_file", {"path": "x.txt", "content": "hi"})
    assert err and "disabled" in txt
    txt, err = btd.execute_tool(lane_ro, "run_shell", {"command": "echo hi"})
    assert err and "disabled" in txt

    lane_rw = {"cwd": str(tmp_path), "out_dir": str(tmp_path / "out"), "read_only": False}
    txt, err = btd.execute_tool(lane_rw, "write_file", {"path": "../escape.txt", "content": "nope"})
    assert err and "outside" in txt
    assert not (tmp_path / "escape.txt").exists()


def test_single_lane_refusal_does_not_abort_sibling(tmp_path: Path) -> None:
    manifest = [
        {"lane_id": "OK", "cwd": str(tmp_path), "prompt": "Say ok.", "read_only": True},
        {"lane_id": "REF", "cwd": str(tmp_path), "prompt": "Refused.", "read_only": True},
    ]
    api = FakeBatchAPI([{
        "lane-0000": lambda r: {"custom_id": r["custom_id"], "result": {"type": "succeeded", "message": {
            "stop_reason": "end_turn", "usage": {}, "content": [{"type": "text", "text": "ok"}]}}},
        "lane-0001": lambda r: {"custom_id": r["custom_id"], "result": {"type": "succeeded", "message": {
            "stop_reason": "refusal", "usage": {}, "content": []}}},
    }])
    state = btd.run_wave(manifest, tmp_path / "work", api, poll_sec=0, sleep_fn=lambda _: None)
    assert state["lanes"]["OK"]["status"] == "done"
    assert state["lanes"]["REF"]["status"] == "blocked"
    assert state["lanes"]["REF"]["error"] == "refusal"
