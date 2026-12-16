import json
import subprocess

import pytest

import prejudge_launcher as pl

OPEN_BUG = {"state": "open", "title": "Fix a thing [bug:low]"}
OPEN_SEC = {"state": "open", "title": "Fix a leak [sec:mid]"}


@pytest.fixture
def lab(monkeypatch, tmp_path):
    """pace() against a fake queue host and a fake GitHub; `answers` maps a PR to its comments after our push."""
    world = {"inflight": [], "titles": {}, "answers": {}, "actions": ""}

    def fake_ssh(_host, cmd, inp=None):
        return subprocess.CompletedProcess(cmd, 0, json.dumps(world["inflight"]), "")

    def fake_gh(path):
        repo_num = path.split("/repos/")[1]
        repo = "/".join(repo_num.split("/")[:2])
        num = int(repo_num.split("/")[3].split("?")[0])
        if "/comments" in path:
            return world["answers"].get((repo, num), []) if "/issues/" in path else []
        if "/reviews" in path:
            return []
        return world["titles"].get((repo, num), OPEN_BUG)

    actions = tmp_path / "ACTIONS.md"
    monkeypatch.setattr(pl, "ssh", fake_ssh)
    monkeypatch.setattr(pl, "gh", fake_gh)
    monkeypatch.setattr(pl, "ACTIONS", str(actions))
    monkeypatch.setattr(pl, "PACING_STATE", str(tmp_path / "pacing.json"))

    def run(ready):
        actions.write_text(world["actions"])
        return [i for i, _lane in pl.pace([[i, ""] for i, _t in ready], dict(ready))]
    world["run"] = run
    return world


def test_security_items_are_not_paced_and_one_other_item_per_repository_goes(lab):
    lab["titles"][("O/r", 3)] = OPEN_SEC
    ready = [("A", "O/r#1"), ("B", "O/r#2"), ("C", "O/r#3"), ("D", "O/other#9")]
    assert lab["run"](ready) == ["A", "C", "D"]


def test_an_unanswered_rework_push_holds_the_next_rework_in_that_repository(lab):
    lab["actions"] = "- 2026-12-15 12:13 UTC https://github.com/O/r/pull/5: pushed signed abc (tree def) and set the body\n"
    assert lab["run"]([("A", "O/r#1")]) == []
    assert "waiting for a maintainer to answer our rework of #5" in open(pl.PACING_STATE).read()


def test_a_maintainer_answer_frees_the_repository_but_a_bystander_does_not(lab):
    lab["actions"] = "- 2026-12-15 12:13 UTC https://github.com/O/r/pull/5: pushed signed abc (tree def) and set the body\n"
    lab["answers"][("O/r", 5)] = [{"user": {"login": "someone"}, "author_association": "NONE"}]
    assert lab["run"]([("A", "O/r#1")]) == []
    lab["answers"][("O/r", 5)].append({"user": {"login": "marmarek"}, "author_association": "MEMBER"})
    assert lab["run"]([("A", "O/r#1")]) == ["A"]


def test_the_same_pr_may_follow_its_own_push_and_in_flight_work_holds_the_repository(lab):
    lab["actions"] = "- 2026-12-15 12:13 UTC https://github.com/O/r/pull/5: pushed signed abc (tree def) and set the body\n"
    assert lab["run"]([("A", "O/r#5")]) == ["A"]
    lab["inflight"] = ["O/other#2"]
    assert lab["run"]([("B", "O/other#1")]) == []
