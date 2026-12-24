import json
import subprocess

import pytest

import docs_publish

CLEAN_REVIEW = ("# Council DOCS-PAGES, round 2 (prose, owner/repo), author anthropic/claude-opus-5-5\n"
                "RESULT: clean (3 valid critiques, 0 blocking points)\n")


@pytest.mark.parametrize("author, credit", [
    ("anthropic/claude-opus-5-5", "Claude Opus 5.5"),
    ("ai-gateway/openrouter/anthropic/claude-sonnet-5.6", "Claude Sonnet 5.6"),
    ("openrouter/anthropic/claude-sonnet-5.5", "Claude Sonnet 5.5"),
    ("ai-gateway-anthropic/claude-sonnet-5-6", "Claude Sonnet 5.6"),
    ("anthropic/claude-sonnet-5-5", "Claude Sonnet 5.5"),
    ("claude-sonnet-5-6", "Claude Sonnet 5.6"),
    ("claude-sonnet-5.6", "Claude Sonnet 5.6"),
    ("gpt-6.3-astra", "GPT 6.3 Astra"),
    ("openai/gpt-6.3-astra", "GPT 6.3 Astra"),
    ("ai-gateway-responses/openai/gpt-6.3-astra", "GPT 6.3 Astra"),
    ("gpt-6.2-sol", "GPT 6.2 Sol"),
    ("openai/gpt-6.2-sol", "GPT 6.2 Sol"),
    ("ai-gateway-responses/openai/gpt-6.2-sol", "GPT 6.2 Sol"),
    ("openai/gpt-6.2-sol (page 1), claude-opus-5-5 (page 2), gpt-6.2-sol (page 3)",
     "GPT 6.2 Sol and Claude Opus 5.5"),
    ("anthropic/claude-fable-5-2 (pages 0-13), anthropic/claude-opus-5-5 (pages 14-25)",
     "Claude Fable 5.2 and Claude Opus 5.5"),
])
def test_credits_only_the_reviewed_draft_authors(author: str, credit: str) -> None:
    summary = (f"# Council DOCS-PAGES, round 2 (prose, owner/repo), author {author}\n"
               "| ai-gateway/gemini/gemini-4-neon | ok | 0 | ready |\n"
               "RESULT: clean (3 valid critiques, 0 blocking points)\n")
    message = docs_publish.commit_message("DOCS-PAGES", {"DOCS-PAGES": summary})
    assert message == f"docs: rewrite pages for clarity\n\nModels used: reviewed draft by {credit}."


def test_findings_keep_the_section_and_credit_each_writer_once() -> None:
    summary = ("# Council FINDINGS-FORUM-GUIDES, round 4 (prose, owner/repo), author "
               "anthropic/claude-opus-5-5 (pages 1-3), ai-gateway-anthropic/claude-opus-5-5 (page 4)\n"
               "RESULT: clean\n")
    assert docs_publish.commit_message("FINDINGS-FORUM-GUIDES", {"FINDINGS-FORUM-GUIDES": summary}) == (
        "findings: write up forum-guides\n\nModels used: reviewed draft by Claude Opus 5.5."
    )


@pytest.mark.parametrize("kind, author, result", [
    ("plan", "anthropic/claude-opus-5-5", "clean"),
    ("prose", "anthropic/claude-opus-5-5", "incomplete"),
    ("prose", "", "clean"),
    ("prose", "ai-gateway-anthropic/claude-fable-5-1", "clean"),
    ("prose", "anthropic/claude-fable-5-1, unknown", "clean"),
    ("prose", "ai-gateway/gemini/gemini-4-neon", "clean"),
    ("prose", "openai/gpt-6x3-astra", "clean"),
    ("prose", "gpt-6.2-sol-preview", "clean"),
    ("prose", "anthropic/gpt-6.2-sol", "clean"),
    ("prose", "openai/claude-opus-5-5", "clean"),
    ("prose", "other/gpt-6.3-astra", "clean"),
    ("prose", "gpt-6.3-astra, gemini-4-carbon", "clean"),
    ("prose", "openai/gpt-6.2-sol", "blocking"),
])
def test_no_commit_for_unsupported_credit_or_missing_approval(kind: str, author: str, result: str) -> None:
    summary = (f"# Council DOCS-PAGES, round 2 ({kind}, owner/repo), author {author}\n"
               f"RESULT: {result}\n")
    assert docs_publish.commit_message("DOCS-PAGES", {"DOCS-PAGES": summary}) is None


def part_record(name: str, result: str, author: str = "anthropic/claude-opus-5-5") -> str:
    return f"# Council {name}, round 9 (prose, owner/repo), author {author}\nRESULT: {result}\n"


@pytest.mark.parametrize("status, results, approved", [
    ("done", {"": "incomplete", "A": "clean", "B": "clean"}, ["DOCS-ADV-A", "DOCS-ADV-B"]),
    ("done: docs.patch holds part E (clean in round 9); parts A to D held",
     {"": "incomplete", "A": "blocking", "E": "clean"}, ["DOCS-ADV-E"]),
    ("done: docs.patch holds parts A to C", {"A": "clean", "B": "clean", "C": "clean", "D": "blocking"},
     ["DOCS-ADV-A", "DOCS-ADV-B", "DOCS-ADV-C"]),
    ("done", {"": "clean", "A": "blocking"}, ["DOCS-ADV"]),
])
def test_part_councils_approve_the_parts_the_patch_holds(status, results, approved):
    records = {"DOCS-ADV" + (f"-{p}" if p else ""): part_record("DOCS-ADV" + (f"-{p}" if p else ""), r)
               for p, r in results.items()}
    chosen = docs_publish.reviewed_parts("DOCS-ADV", status, records)
    assert sorted(chosen) == approved
    assert docs_publish.commit_message("DOCS-ADV", chosen) == (
        "docs: rewrite adv for clarity\n\nModels used: reviewed draft by Claude Opus 5.5.")


@pytest.mark.parametrize("status, results", [
    ("done", {"": "incomplete", "A": "clean", "B": "blocking"}),
    ("done: docs.patch holds part E", {"A": "clean"}),
    ("done", {"": "incomplete"}),
])
def test_no_commit_when_a_held_or_missing_part_is_not_clean(status, results):
    records = {"DOCS-ADV" + (f"-{p}" if p else ""): part_record("DOCS-ADV" + (f"-{p}" if p else ""), r)
               for p, r in results.items()}
    assert docs_publish.commit_message("DOCS-ADV", docs_publish.reviewed_parts("DOCS-ADV", status, records)) is None


@pytest.mark.parametrize("names, record", [
    (["round-5", "round-5-incomplete-1", "round-5-incomplete-2", "round-6"], "round-6"),
    (["round-4", "round-5-incomplete-1"], "round-5-incomplete-1"),
    (["round-5-incomplete-1", "round-5"], "round-5"),
    (["round-9", "round-10"], "round-10"),
])
def test_the_review_record_is_the_highest_round_and_its_rerun(names, record):
    assert max(names, key=docs_publish.round_order) == record


@pytest.fixture
def tracker(monkeypatch, tmp_path):
    """main() against a fake lab host whose patch never applies; the gate push script does `git add -A`."""
    host = {"dirty": False, "calls": []}

    def fake_ssh(_host, cmd, inp=None, timeout=300):
        host["calls"].append(cmd)
        if cmd.startswith("head -n1"):
            out = "done\nHASPATCH\n"
        elif cmd.startswith("python3 - DOCS-PAGES"):
            out = "OK\n"
        elif cmd == "python3 -":
            out = json.dumps({"DOCS-PAGES": CLEAN_REVIEW})
        elif "git apply" in cmd:
            return subprocess.CompletedProcess(cmd, 1, "", "error: patch failed: README.md:12")
        elif cmd.endswith("git status --porcelain"):
            out = " M README.md\n" if host["dirty"] else ""
        else:
            out = ""
        return subprocess.CompletedProcess(cmd, 0, out, "")

    monkeypatch.setattr(docs_publish, "ssh", fake_ssh)
    monkeypatch.setattr(docs_publish, "lane_host", lambda lane: "aws2")
    monkeypatch.setattr(docs_publish, "LOCK", str(tmp_path / "tracker.lock"))
    monkeypatch.setattr(docs_publish.subprocess, "run", lambda args, **kw: subprocess.CompletedProcess(args, 0, "", ""))
    return host


def test_a_checkout_with_changes_of_unknown_origin_is_never_reset(tracker):
    tracker["dirty"] = True
    assert docs_publish.main("DOCS-PAGES") == 1
    assert not any("git reset" in cmd for cmd in tracker["calls"])


def test_a_failed_apply_is_undone_so_the_next_push_cannot_commit_it(tracker):
    assert docs_publish.main("DOCS-PAGES") == 1
    applied = next(n for n, cmd in enumerate(tracker["calls"]) if "git apply" in cmd)
    assert any("git reset -q --hard HEAD && git clean -q -fd" in cmd for cmd in tracker["calls"][applied + 1:])



def test_machine_ids_are_redacted_only_in_the_text_files_the_patch_changed(tmp_path):
    mid = "65dc728a66bd4c0497f97e5429e710fd"
    line = f"cmdline=systemd.machine_id={mid} root=/dev/mapper/dmroot ro\n"
    git = ["git", "-C", str(tmp_path), "-c", "user.name=t", "-c", "user.email=<email>"]
    subprocess.run(git + ["init", "-q"], check=True)
    (tmp_path / "README.md").write_text("title\n")
    (tmp_path / "old.log").write_text(line)
    subprocess.run(git + ["add", "-A"], check=True)
    subprocess.run(git + ["commit", "-q", "-m", "base"], check=True)
    (tmp_path / "README.md").write_text("title\n" + line)
    (tmp_path / "logs").mkdir()
    (tmp_path / "logs" / "boot.log").write_text(line)
    (tmp_path / "shot.png").write_bytes(line.encode())
    out = subprocess.run(["bash", "-c", docs_publish.SCRUB.replace(docs_publish.TRACKER, str(tmp_path))],
                         capture_output=True, text=True, check=True).stdout.split("\n")
    assert sorted(o for o in out if o) == ["scrubbed README.md", "scrubbed logs/boot.log"]
    for changed in ("README.md", "logs/boot.log"):
        text = (tmp_path / changed).read_text()
        assert mid not in text and "systemd.machine_id=<redacted> root=" in text
    assert (tmp_path / "old.log").read_text() == line
    assert (tmp_path / "shot.png").read_bytes() == line.encode()


def test_linked_proof_folders_and_their_siblings_are_published_in_one_push_before_the_patch(monkeypatch, tmp_path):
    calls, runs = [], []

    def fake_ssh(_host, cmd, inp=None, timeout=300):
        calls.append(cmd)
        out = ""
        if cmd.startswith("head -n1"):
            out = "done\nHASPATCH\n"
        elif cmd.startswith("python3 - DOCS-PAGES") or cmd.startswith("python3 - DOCS-PAGES "):
            out = "OK\n"
        elif cmd == "python3 -":
            out = json.dumps({"DOCS-PAGES": CLEAN_REVIEW})
        elif cmd.startswith("cat ") and cmd.endswith("/docs.patch"):
            out = "+See [the undo runs](../proofs/owner__repo__undo-steps/README.md).\n"
        elif cmd.startswith("cd ") and "proof-for-publish" in cmd and "README.md" in cmd:
            out = "owner__repo__undo-steps\nowner__repo__sibling\n"
        elif cmd.startswith("cat ") and "proof-for-publish/owner__repo__undo-steps/" in cmd:
            out = "See [the other run](../owner__repo__sibling/README.md).\n"
        elif cmd.startswith("head -n 5"):
            out = "# Undo steps, tested\n"
        return subprocess.CompletedProcess(cmd, 0, out, "")

    def fake_run(args, **kw):
        runs.append(list(args))
        return subprocess.CompletedProcess(args, 0, "", "")

    monkeypatch.setattr(docs_publish, "ssh", fake_ssh)
    monkeypatch.setattr(docs_publish, "lane_host", lambda lane: "aws2")
    monkeypatch.setattr(docs_publish, "LOCK", str(tmp_path / "tracker.lock"))
    monkeypatch.setattr(docs_publish.subprocess, "run", fake_run)
    docs_publish.main("DOCS-PAGES")
    published = [r for r in runs if docs_publish.PUBLISH in r]
    assert len(published) == 1
    assert [published[0][i + 1] for i, a in enumerate(published[0]) if a == "--name"] == ["owner__repo__sibling", "owner__repo__undo-steps"]
    applied = next(n for n, cmd in enumerate(calls) if "git apply" in cmd)
    tracker_check = next(n for n, cmd in enumerate(calls) if cmd.startswith("cd /srv/qubes-lab/tracker/proofs"))
    assert tracker_check < applied
