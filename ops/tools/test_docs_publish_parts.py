import json
import subprocess
import sys

import pytest

import docs_publish

# Lanes of docs.queue as they are named today: DOCS-ADV-02-1 and the -A2 successors of its sibling sub-lanes.
QUEUED = {"DOCS-ADV-02-1", "DOCS-ADV-02-2-A2", "DOCS-ADV-02-3-A2"}


def record(council: str, result: str, kind: str = "prose") -> str:
    return f"# Council {council}, round 9 ({kind}, owner/repo), author anthropic/claude-opus-5-5\nRESULT: {result}\n"


def councils(lane: str, results: dict) -> dict:
    """The newest review record of each council, by suffix ("" is the lane's own council, "7" is <lane>-7)."""
    names = {suffix: f"{lane}-{suffix}" if suffix else lane for suffix in results}
    return {names[s]: record(names[s], r) for s, r in results.items()}


def read_councils(tmp_path, lane: str, folders: dict) -> dict:
    """COUNCIL_RECORD run as main() runs it on a host (python3 - on stdin), over fake council folders {council: {round:
    RESULT}} that alternate between aws2's council directory and the lab host's."""
    bases = [("/srv/lanes/council", tmp_path / "aws2"), ("/srv/qubes-lab/runs/completion-20261212/COUNCIL", tmp_path / "lab")]
    for n, (council, rounds) in enumerate(folders.items()):
        for name, result in rounds.items():
            folder = bases[n % 2][1] / council / name
            folder.mkdir(parents=True)
            (folder / "SUMMARY.md").write_text(record(council, result))
    script = docs_publish.COUNCIL_RECORD % {"lane": lane}
    for real, fake in bases:
        script = script.replace(real, str(fake))
    out = subprocess.run([sys.executable, "-"], input=script, capture_output=True, text=True, check=True).stdout
    return json.loads(out)


@pytest.fixture
def queued(monkeypatch):
    monkeypatch.setattr(docs_publish, "QUEUE_LANES", QUEUED)


@pytest.fixture
def publish(monkeypatch, tmp_path, capsys):
    """main() on fake hosts: the lane is done, its docs.patch passes the Gemini text check, and its council records are
    the given ones. Returns main()'s exit code and the last line it printed, the one docs_loop.sh logs."""
    def run(lane: str, records: dict) -> tuple[int, str]:
        def fake_ssh(_host, cmd, inp=None, timeout=300):
            if cmd.startswith("head -n1"):
                out = "done\nHASPATCH\n"
            elif cmd == "python3 -":
                out = json.dumps(records)
            else:
                out = "OK\n"
            return subprocess.CompletedProcess(cmd, 0, out, "")

        monkeypatch.setattr(docs_publish, "ssh", fake_ssh)
        code = docs_publish.main(lane)
        return code, capsys.readouterr().out.splitlines()[-1]

    monkeypatch.setattr(docs_publish, "lane_host", lambda lane: "aws2")
    monkeypatch.setattr(docs_publish, "LOCK", str(tmp_path / "tracker.lock"))
    monkeypatch.setattr(docs_publish.subprocess, "run", lambda args, **kw: subprocess.CompletedProcess(args, 0, "", ""))
    return run


def test_numbered_part_councils_are_read_and_approve_the_patch(tmp_path):
    """DOCS-PAGES-A2 split its review into part councils DOCS-PAGES-A2-1 to -8, each clean in its newest round."""
    folders = {"DOCS-PAGES-A2": {"round-3": "incomplete"},
               **{f"DOCS-PAGES-A2-{n}": {"round-1": "blocking", "round-2": "clean"} for n in range(1, 9)}}
    records = read_councils(tmp_path, "DOCS-PAGES-A2", folders)
    chosen = docs_publish.reviewed_parts("DOCS-PAGES-A2", "done", records)
    assert docs_publish.commit_message("DOCS-PAGES-A2", chosen) == (
        "docs: rewrite pages-a2 for clarity\n\nModels used: reviewed draft by Claude Opus 5.5.")


def test_only_a_letter_or_one_or_two_digits_after_the_lane_name_make_a_part_council(tmp_path):
    """FINDINGS-EXP-U31-A2 is the next lane, not a part of FINDINGS-EXP-U31, and neither are its own parts."""
    folders = {"FINDINGS-EXP-U31" + (f"-{s}" if s else ""): {"round-1": "clean"}
               for s in ("", "A", "7", "12", "A2", "A2-1", "123")}
    assert sorted(read_councils(tmp_path, "FINDINGS-EXP-U31", folders)) == [
        "FINDINGS-EXP-U31", "FINDINGS-EXP-U31-12", "FINDINGS-EXP-U31-7", "FINDINGS-EXP-U31-A"]


@pytest.mark.parametrize("status, results, approved", [
    ("done", {"": "incomplete", **{str(n): "clean" for n in range(1, 13)}}, [f"DOCS-ADV-{n}" for n in range(1, 13)]),
    ("done: docs.patch holds parts 3 to 12; parts 1 and 2 held",
     {"1": "blocking", "2": "blocking", **{str(n): "clean" for n in range(3, 13)}}, [f"DOCS-ADV-{n}" for n in range(3, 13)]),
    ("done: docs.patch holds parts 3-12",
     {"1": "blocking", "2": "blocking", **{str(n): "clean" for n in range(3, 13)}}, [f"DOCS-ADV-{n}" for n in range(3, 13)]),
    ("done: docs.patch holds parts 1 and 2", {"A": "blocking", "1": "clean", "2": "clean"}, ["DOCS-ADV-1", "DOCS-ADV-2"]),
    ("done", {"": "clean", "1": "blocking"}, ["DOCS-ADV"]),
])
def test_numbered_part_councils_approve_the_parts_the_patch_holds(status, results, approved):
    chosen = docs_publish.reviewed_parts("DOCS-ADV", status, councils("DOCS-ADV", results))
    assert sorted(chosen) == sorted(approved)
    assert docs_publish.commit_message("DOCS-ADV", chosen) == (
        "docs: rewrite adv for clarity\n\nModels used: reviewed draft by Claude Opus 5.5.")


@pytest.mark.parametrize("status, results", [
    ("done", {"": "incomplete", **{str(n): "clean" for n in range(1, 10)}, "10": "blocking"}),
    ("done", {"1": "clean", "2": "incomplete"}),
    ("done: docs.patch holds parts 1 to 10", {str(n): "clean" for n in range(1, 10)}),
], ids=["two-digit-part-not-clean", "one-digit-part-not-clean", "named-part-never-reviewed"])
def test_no_commit_when_a_numbered_part_is_not_clean_or_missing(status, results):
    chosen = docs_publish.reviewed_parts("DOCS-ADV", status, councils("DOCS-ADV", results))
    assert docs_publish.commit_message("DOCS-ADV", chosen) is None


@pytest.mark.parametrize("status, results", [
    ("done", {"A": "clean", "B": "clean", "1": "clean", "2": "clean"}),
    ("done: docs.patch holds parts A to C and 1", {"A": "clean", "B": "clean", "C": "clean", "1": "clean"}),
    ("done: docs.patch holds parts 10 to A", {"A": "clean", "10": "clean", "11": "clean"}),
], ids=["letters-and-numbers", "named-letters-and-numbers", "named-mixed-range"])
def test_parts_that_mix_letters_and_numbers_are_refused(status, results):
    with pytest.raises(docs_publish.PartsRefused):
        docs_publish.reviewed_parts("DOCS-ADV", status, councils("DOCS-ADV", results))


@pytest.mark.parametrize("status, results", [
    ("done", {"": "incomplete", "1": "clean"}),
    ("done", {"1": "clean", "4": "clean", "5": "clean"}),
    ("done: docs.patch holds parts 1, 4 and 5", {"1": "clean", "4": "clean", "5": "clean"}),
])
def test_a_queued_lanes_council_among_the_parts_is_refused(queued, status, results):
    """DOCS-ADV-02-1 is a lane of docs.queue, so its council is never part 1 of a lane DOCS-ADV-02."""
    with pytest.raises(docs_publish.PartsRefused):
        docs_publish.reviewed_parts("DOCS-ADV-02", status, councils("DOCS-ADV-02", results))


def test_status_can_name_the_parts_beside_a_queued_lanes_council(queued):
    records = councils("DOCS-ADV-02", {"1": "clean", "4": "clean", "5": "clean"})
    chosen = docs_publish.reviewed_parts("DOCS-ADV-02", "done: docs.patch holds parts 4 and 5", records)
    assert sorted(chosen) == ["DOCS-ADV-02-4", "DOCS-ADV-02-5"]


@pytest.mark.parametrize("results, approved", [
    ({"": "incomplete", "A2": "clean"}, None),
    ({"": "incomplete", "A": "clean", "A2": "blocking"}, ["FINDINGS-EXP-U31-A"]),
])
def test_the_next_lanes_council_is_never_a_part(results, approved):
    """FINDINGS-EXP-U31-A2 is the lane after FINDINGS-EXP-U31: its council neither approves nor blocks that lane."""
    chosen = docs_publish.reviewed_parts("FINDINGS-EXP-U31", "done", councils("FINDINGS-EXP-U31", results))
    assert (None if chosen is None else sorted(chosen)) == approved


def test_a_plan_council_named_after_the_lane_leaves_the_decision_to_its_part_councils():
    """DOCS-ADV-02-2-A2 on 18 Dec: a clean plan round under the lane's own name, and clean prose rounds by Claude Opus 5.5
    for pages 24 to 45, with STATUS "done"."""
    lane = "DOCS-ADV-02-2-A2"
    records = {lane: record(lane, "clean", "plan"), **councils(lane, {str(n): "clean" for n in range(24, 46)})}
    chosen = docs_publish.reviewed_parts(lane, "done", records)
    assert sorted(chosen) == [f"{lane}-{n}" for n in range(24, 46)]
    assert docs_publish.commit_message(lane, chosen) == (
        "docs: rewrite adv-02-2-a2 for clarity\n\nModels used: reviewed draft by Claude Opus 5.5.")


@pytest.mark.parametrize("kind, approved", [
    ("prose", ["DOCS-ADV"]),
    ("plan", ["DOCS-ADV-1", "DOCS-ADV-2"]),
    ("patch", ["DOCS-ADV-1", "DOCS-ADV-2"]),
    ("shape", ["DOCS-ADV-1", "DOCS-ADV-2"]),
])
def test_only_a_clean_prose_own_council_takes_precedence_over_the_parts(kind, approved):
    records = {"DOCS-ADV": record("DOCS-ADV", "clean", kind), **councils("DOCS-ADV", {"1": "clean", "2": "blocking"})}
    assert sorted(docs_publish.reviewed_parts("DOCS-ADV", "done", records)) == approved


def test_a_plan_own_council_without_part_councils_is_still_refused():
    records = {"DOCS-ADV": record("DOCS-ADV", "clean", "plan")}
    assert docs_publish.commit_message("DOCS-ADV", docs_publish.reviewed_parts("DOCS-ADV", "done", records)) is None


@pytest.mark.parametrize("lane, results, named", [
    ("DOCS-ADV", {"A": "clean", "1": "clean"}, {"DOCS-ADV-1", "DOCS-ADV-A"}),
    ("DOCS-ADV-02", {"1": "clean", "4": "clean"}, {"DOCS-ADV-02-1"}),
    ("DOCS-ADV-02", {"A": "clean", "1": "clean"}, {"DOCS-ADV-02-1"}),
], ids=["mixed-parts", "queued-lane-council", "queued-and-mixed"])
def test_each_new_refusal_names_its_councils_in_the_line_the_docs_loop_logs(publish, queued, lane, results, named):
    records = councils(lane, results)
    code, line = publish(lane, records)
    assert code == 1
    assert line.startswith(f"DOCS-PUBLISH-FAIL {lane}: ")
    assert {council for council in records if council in line} == named


def test_a_missing_queue_has_no_lanes(tmp_path):
    """docs_loop.sh runs without findings.queue, so the publisher must too."""
    assert docs_publish.queue_lanes(str(tmp_path / "findings.queue")) == set()


def test_a_queue_that_exists_but_cannot_be_read_stops_the_run(tmp_path):
    """A directory where the queue should be: open() fails for every user, root included."""
    (tmp_path / "findings.queue").mkdir()
    with pytest.raises(IsADirectoryError):
        docs_publish.queue_lanes(str(tmp_path / "findings.queue"))


def test_each_queue_entry_names_a_lane(tmp_path):
    queue = tmp_path / "docs.queue"
    queue.write_text("# lane model thinking brief\n\nDOCS-ADV-02-1 anthropic/claude-fable-5-2 max b.md writer\n"
                     "FINDINGS-EXP-U31-A2 anthropic/claude-fable-5-2 max b.md writer after=EXP-U31\n")
    assert docs_publish.queue_lanes(str(queue)) == {"DOCS-ADV-02-1", "FINDINGS-EXP-U31-A2"}


def test_the_module_loads_both_queues_into_queue_lanes(tmp_path):
    """QUEUE_LANES as the module builds it when it loads, from a copy whose queue paths point at two fake queues."""
    (tmp_path / "docs.queue").write_text("DOCS-ONE anthropic/claude-opus-5-5 max b.md writer\n")
    (tmp_path / "findings.queue").write_text("FINDINGS-ONE anthropic/claude-opus-5-5 max b.md writer\n")
    module = open(docs_publish.__file__).read()
    for queue in ("docs.queue", "findings.queue"):
        module = module.replace(f"/home/user/sec/ledger/{queue}", str(tmp_path / queue))
    (tmp_path / "docs_publish.py").write_text(module)
    out = subprocess.run([sys.executable, "-c", "import docs_publish, json; print(json.dumps(sorted(docs_publish.QUEUE_LANES)))"],
                         cwd=tmp_path, capture_output=True, text=True, check=True).stdout
    assert json.loads(out) == ["DOCS-ONE", "FINDINGS-ONE"]
