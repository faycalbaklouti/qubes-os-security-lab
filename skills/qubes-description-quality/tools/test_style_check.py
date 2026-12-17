import datetime
import os
import subprocess
import sys

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
SCRIPT = os.path.join(HERE, "style_check.py")
REPO = "QubesOS/qubes-desktop-linux-menu"
TITLE = "Reload renamed templates in the menu [bug:mid]"
MODELS = ("Models used: finding by Claude Fable 5.2, verification by Gemini 4 Neon, patch by Claude Fable 5.2, "
          "review by GPT 6.2 Astra, text by Claude Opus 5.5.")
DISCLOSURE = "Written with AI assistance."
OPENING = ("Starting a disposable from the App Menu fails when its template was renamed while the menu was open. "
           "The menu keeps the old name and qubesd refuses the start.")
TEST_FOLD = ("<details><summary><strong>Testing and verification</strong></summary>\n\n"
             "The new test renames a template and starts a disposable from the menu. It fails before the change and "
             "passes after. Record: https://example.org/proof\n\n</details>")
FOLD = ("<details><summary>After: the disposable starts</summary>\n\n```\n$ qvm-run --dispvm=fedora-dvm true\n```\n"
        "</details>")
GOOD_PR = "\n\n".join([
    OPENING,
    "The menu caches template names and never refreshes them on a rename event. It now reloads the entry when "
    "the rename event arrives.",
    TEST_FOLD,
    FOLD,
    "Fixes QubesOS/qubes-issues#12345",
    MODELS,
    DISCLOSURE,
]) + "\n"
GOOD_ISSUE = "\n\n".join([
    "### Qubes OS release\n\nR4.3 (qubes-desktop-linux-menu 1.2.3)",
    "### Brief summary\n\n" + OPENING,
    "### Steps to reproduce\n\n1. Open the App Menu.\n2. Rename the template `fedora-42-xfce` in Qube Manager.\n"
    "3. Start a disposable from the menu.",
    "### Expected behavior\n\nThe disposable starts.",
    "### Actual behavior\n\nNothing starts.",
    "### Additional information\n\nFix: QubesOS/qubes-desktop-linux-menu#99",
    MODELS,
    DISCLOSURE,
]) + "\n"
SEC_OPENING = ("A malicious qube that controls its own window properties can draw a window without the colored frame, "
               "so dom0 shows it as trusted. Shown on Qubes OS 4.3.2 with a test qube.")
GOOD_COMMIT = ("Reload renamed templates in the menu\n\nThe menu cached template names and never refreshed them,\n"
               "so a renamed template could not start a disposable.\n\nFixes QubesOS/qubes-issues#12345\n")


def check(tmp_path, kind, text, *args, linguistics=False):
    path = tmp_path / "input.txt"
    path.write_text(text, encoding="utf-8")
    cmd = [sys.executable, SCRIPT, "--kind", kind, *args]
    if not linguistics:
        cmd.append("--no-linguistics")
    proc = subprocess.run(cmd + [str(path)], capture_output=True, text=True)
    return proc.returncode, proc.stdout + proc.stderr


def failed(out, check_name):
    return [ln for ln in out.splitlines() if ln.startswith("FAIL %s:" % check_name)]


def pr(tmp_path, text, title=TITLE, repo=REPO):
    return check(tmp_path, "pr-body", text, "--repo", repo, "--title", title)


def test_clean_pr_body_passes(tmp_path):
    rc, out = pr(tmp_path, GOOD_PR)
    assert rc == 0, out
    assert "result: 0 failures" in out


def test_length_never_fails_and_is_reported(tmp_path):
    long_text = GOOD_PR.replace(OPENING, OPENING + " " + "The menu reloads the entry. " * 300)
    rc, out = pr(tmp_path, long_text)
    assert rc == 0, out
    words = [ln for ln in out.splitlines() if ln.startswith("INFO words:")]
    assert words and int(words[0].split()[2]) > 900
    assert "never a gate" in words[0]


def test_fold_without_summary_fails(tmp_path):
    rc, out = pr(tmp_path, GOOD_PR.replace("<details><summary>After: the disposable starts</summary>", "<details>"))
    assert rc == 1 and failed(out, "details"), out


def test_unbalanced_fold_fails(tmp_path):
    rc, out = pr(tmp_path, GOOD_PR.replace("</details>", ""))
    assert rc == 1 and failed(out, "details"), out


def test_disclosure_must_be_last(tmp_path):
    moved = GOOD_PR.replace("\n\n" + DISCLOSURE, "").replace("Fixes QubesOS", DISCLOSURE + "\n\nFixes QubesOS")
    rc, out = pr(tmp_path, moved)
    assert rc == 1 and failed(out, "disclosure"), out


def test_a_disclosure_is_required(tmp_path):
    # Since 15 Dec a body without a model line must end with the one-sentence disclosure instead.
    rc, out = pr(tmp_path, GOOD_PR.replace(MODELS + "\n\n", ""))
    assert rc == 1 and failed(out, "disclosure"), out


def test_models_line_needs_real_model_names(tmp_path):
    rc, out = pr(tmp_path, GOOD_PR.replace(MODELS, "Models used: finding by <model>, text by <model>."))
    assert rc == 1 and failed(out, "models-line") and failed(out, "placeholder"), out


def test_models_line_sits_right_before_disclosure(tmp_path):
    moved = GOOD_PR.replace(MODELS + "\n\n", "").replace("Fixes QubesOS", MODELS + "\n\nFixes QubesOS")
    rc, out = pr(tmp_path, moved)
    assert rc == 1 and failed(out, "models-line"), out


def test_model_name_outside_trailer_fails(tmp_path):
    rc, out = pr(tmp_path, GOOD_PR.replace("The menu caches", "Gemini found that the menu caches"))
    assert rc == 1 and failed(out, "model-name"), out


def test_other_projects_need_a_disclosure_but_not_the_qubes_line(tmp_path):
    text = GOOD_PR.replace("\n\n" + DISCLOSURE, "")
    rc, out = pr(tmp_path, text, repo="mirage/qubes-mirage-firewall")
    assert rc == 0, out
    bare = text.replace("\n\n" + MODELS, "")
    rc, out = pr(tmp_path, bare, repo="mirage/qubes-mirage-firewall")
    assert rc == 1 and failed(out, "disclosure"), out
    rc, out = pr(tmp_path, bare + "\n\nWritten with AI assistance: Claude Opus 5.5 wrote the patch and this text and GPT 6.3 Astra "
                 "reviewed them, with nothing checked by hand.", repo="mirage/qubes-mirage-firewall")
    assert rc == 0, out


def test_a_pr_sentence_names_the_models(tmp_path):
    bare = GOOD_PR.replace("\n\n" + MODELS, "").replace("\n\n" + DISCLOSURE, "")
    rc, out = pr(tmp_path, bare + "\n\nWritten with AI assistance: AI models wrote the patch and this text, with nothing checked by hand.")
    assert rc == 1 and failed(out, "disclosure"), out
    rc, out = pr(tmp_path, bare + "\n\nWritten with AI assistance: Claude Opus 5.5 wrote the patch and this text, with nothing checked by hand.")
    assert rc == 1 and failed(out, "disclosure"), out
    rc, out = pr(tmp_path, bare + "\n\nWritten with AI assistance: Claude Opus 5.5 wrote the patch and this text and GPT 6.3 Astra "
                 "cut it for length, with nothing checked by hand.")
    assert rc == 1 and failed(out, "disclosure"), out
    rc, out = pr(tmp_path, bare + "\n\nWritten with AI assistance: Claude Opus 5.5 wrote the patch and this text and GPT 6.3 Astra "
                 "reviewed them, with nothing checked by hand.")
    assert rc == 0, out


def test_comment_needs_models_in_parentheses(tmp_path):
    body = "Done: the menu reloads the entry on rename.\n\n"
    rc, out = check(tmp_path, "comment", body + DISCLOSURE + "\n", "--repo", REPO)
    assert rc == 1 and failed(out, "disclosure"), out
    rc, out = check(tmp_path, "comment", body + "Written with AI assistance (reply drafted by Claude Opus 5.5).\n",
                    "--repo", REPO)
    assert rc == 0, out
    rc, out = check(tmp_path, "comment", body + "Written with AI assistance (Claude Fable 5.1 wrote the two commits, "
                    "Claude Opus 5.5 drafted this comment, GPT 6.3 Astra cut it for length).\n", "--repo", REPO)
    assert rc == 1 and failed(out, "disclosure"), out
    rc, out = check(tmp_path, "comment", body + "Written with AI assistance (Claude Fable 5.1 wrote the two commits, "
                    "GPT 6.3 Astra reviewed them and cut this comment, Claude Opus 5.5 drafted the comment).\n", "--repo", REPO)
    assert rc == 0, out


@pytest.mark.parametrize("title", ["Reload renamed templates in the menu", "Reload templates [bug:urgent]",
                                   "Reload templates [fix:mid]"])
def test_title_needs_kind_priority_tag(tmp_path, title):
    rc, out = pr(tmp_path, GOOD_PR, title=title)
    assert rc == 1 and failed(out, "title"), out


@pytest.mark.parametrize("snippet", [
    "Tested in e2e-example-work first.", "See EXP-Z99 for details.", "Queued as JQ-0000.", "It ran on perf9bm.",
    "The STYLE-EXAMPLE notes say so.", "As EXAMPLE-RUN-20260101 found.", "Logs in /srv/lanes/EXAMPLE/notes.md.",
    "Checked with council.py.", "Instance <aws-instance-id> ran it.", "The mirror at 52.1.2.3 answered.",
    "The orchestrator queued it.", "This ran in a nested lab.", "KSM was on.",
])
def test_internal_vocabulary_fails(tmp_path, snippet):
    rc, out = pr(tmp_path, GOOD_PR.replace("Record:", snippet + " Record:"))
    assert rc == 1 and failed(out, "internal"), out


@pytest.mark.parametrize("snippet", [
    "The qube at 10.137.0.5 answered.", "It needs qubes-rpm 4.14.2.1 or later.",
    "Xen 4.19.6.1 ran cleanly.", "Copied into /home/user/QubesIncoming on disp1234.",
    "The nested lab added 40 ms of latency to each call.",
])
def test_allowed_vocabulary_passes(tmp_path, snippet):
    rc, out = pr(tmp_path, GOOD_PR.replace("Record:", snippet + " Record:"))
    assert rc == 0, out


def test_denylist_entries_fail_without_being_printed(tmp_path, monkeypatch):
    deny = tmp_path / "deny.txt"
    deny.write_text("secret-host-name\n", encoding="utf-8")
    monkeypatch.setenv("STYLE_CHECK_DENYLIST", str(deny))
    rc, out = pr(tmp_path, GOOD_PR.replace("Record:", "On secret-host-name. Record:"))
    assert rc == 1 and failed(out, "internal") and "secret-host-name" not in out, out


def test_sec_item_needs_all_four_grounds(tmp_path):
    text = GOOD_PR.replace(OPENING, SEC_OPENING)
    rc, out = pr(tmp_path, text, title="Keep the frame on override-redirect windows [sec:mid]")
    assert rc == 0, out
    rc, out = pr(tmp_path, text.replace(" Shown on Qubes OS 4.3.2 with a test qube.", ""),
                 title="Keep the frame on override-redirect windows [sec:mid]")
    assert rc == 1 and "what was shown" in "\n".join(failed(out, "security-grounds")), out


def test_issue_uses_exactly_the_template_headings(tmp_path):
    args = ("--repo", "QubesOS/qubes-issues", "--title", "App Menu cannot start a renamed template's disposable "
            "[bug:mid]")
    rc, out = check(tmp_path, "issue", GOOD_ISSUE, *args)
    assert rc == 0, out
    extra = GOOD_ISSUE.replace("### Additional information", "### Workaround\n\nRestart the menu.\n\n"
                               "### Additional information")
    rc, out = check(tmp_path, "issue", extra, *args)
    assert rc == 1 and failed(out, "template"), out


@pytest.mark.parametrize("change,name", [
    (("Fixes QubesOS", "## Testing\n\nFixes QubesOS"), "headings"),
    (("Fixes QubesOS", "- **Cause:** the cache\n\nFixes QubesOS"), "bold-label"),
    (("refuses the start.", "refuses the start \u2014 always."), "dash"),
    (("refuses the start.", "refuses the start. \u2705"), "emoji"),
])
def test_markup_rules(tmp_path, change, name):
    rc, out = pr(tmp_path, GOOD_PR.replace(*change))
    assert rc == 1 and failed(out, name), out


def commit(tmp_path, text, repo=REPO):
    return check(tmp_path, "commit-msg", text, "--repo", repo)


def test_clean_commit_passes(tmp_path):
    rc, out = commit(tmp_path, GOOD_COMMIT)
    assert rc == 0, out


@pytest.mark.parametrize("subject", ["Reload renamed templates in the menu.", "Reload templates [bug:mid]",
                                     "Reload the renamed templates in the menu when a rename event arrives"])
def test_commit_subject_rules(tmp_path, subject):
    rc, out = commit(tmp_path, GOOD_COMMIT.replace("Reload renamed templates in the menu", subject, 1))
    assert rc == 1 and failed(out, "subject"), out


def test_commit_subject_limit_follows_repository(tmp_path):
    at_limit = "R" + "e" * 59
    rc, out = commit(tmp_path, GOOD_COMMIT.replace("Reload renamed templates in the menu", at_limit, 1))
    assert rc == 0, out
    rc, out = commit(tmp_path, GOOD_COMMIT.replace("Reload renamed templates in the menu", at_limit + "e", 1))
    assert rc == 1 and failed(out, "subject"), out


def test_commit_needs_blank_second_line(tmp_path):
    rc, out = commit(tmp_path, GOOD_COMMIT.replace("menu\n\nThe menu", "menu\nThe menu", 1))
    assert rc == 1 and failed(out, "subject"), out


def test_tool_coauthor_fails_but_person_passes(tmp_path):
    rc, out = commit(tmp_path, GOOD_COMMIT + "Co-authored-by: Sisyphus <clio-agent@sisyphuslabs.ai>\n")
    assert rc == 1 and failed(out, "trailer"), out
    rc, out = commit(tmp_path, GOOD_COMMIT + "Co-authored-by: Jane Doe <jane@example.org>\n")
    assert rc == 0, out


def test_short_issue_reference_fails_in_qubes_repositories(tmp_path):
    text = GOOD_COMMIT.replace("Fixes QubesOS/qubes-issues#12345", "Fixes #12")
    rc, out = commit(tmp_path, text)
    assert rc == 1 and failed(out, "issue-ref"), out
    rc, out = commit(tmp_path, text, repo="mirage/qubes-mirage-firewall")
    assert rc == 0, out


def test_uncommon_prefix_only_warns(tmp_path):
    rc, out = commit(tmp_path, GOOD_COMMIT.replace("Reload renamed", "zzz: reload renamed", 1))
    assert rc == 0 and "WARN prefix:" in out, out


def test_mail_without_signed_off_by(tmp_path):
    mail = "The parser reads past the buffer when the length is zero.\n\nAssisted-by: Claude Fable 5.2\n"
    rc, out = check(tmp_path, "mail", mail)
    assert rc == 0, out
    rc, out = check(tmp_path, "mail", mail + "Signed-off-by: Someone <someone@example.org>\n")
    assert rc == 1 and failed(out, "signed-off-by"), out


def git(repo, *args):
    env = dict(os.environ, GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@example.org", GIT_COMMITTER_NAME="t",
               GIT_COMMITTER_EMAIL="t@example.org")
    return subprocess.run(["git", *args], cwd=repo, env=env, check=True, capture_output=True, text=True).stdout


BLOCK = ("    if not rules:\n        return None\n    expired = [r for r in rules if r.expire]\n"
         "    nearest = min(r.expire for r in expired)\n    log.debug('nearest %s', nearest)\n")


@pytest.fixture
def branch(tmp_path):
    repo = tmp_path / "repo"
    (repo / "pkg").mkdir(parents=True)
    (repo / "tests").mkdir()
    (repo / "pkg" / "mod.py").write_text("def load(rules):\n    return rules\n", encoding="utf-8")
    (repo / "tests" / "test_mod.py").write_text("def test_load():\n    assert True\n", encoding="utf-8")
    git(repo, "init", "-q", "-b", "main")
    git(repo, "add", ".")
    git(repo, "commit", "-q", "-m", "base")
    base = git(repo, "rev-parse", "HEAD").strip()
    return repo, base


def shape(repo, base, *args):
    cmd = [sys.executable, SCRIPT, "--kind", "shape", "--git", str(repo), "--base", base, *args]
    proc = subprocess.run(cmd, capture_output=True, text=True)
    return proc.returncode, proc.stdout + proc.stderr


def test_shape_reports_copies_test_ratio_and_tree(branch):
    repo, base = branch
    code = "def load(rules):\n" + BLOCK + "    return rules\n\n\ndef clone(rules):\n" + BLOCK + "    return rules\n"
    (repo / "pkg" / "mod.py").write_text(code, encoding="utf-8")
    tests = "".join("def test_case_%d():\n    rules = make_rules(%d)\n    result = load(rules)\n"
                    "    assert result is not None\n    assert len(result) == %d\n\n" % (i, i, i) for i in range(40))
    (repo / "tests" / "test_mod.py").write_text(tests, encoding="utf-8")
    git(repo, "commit", "-q", "-am", "head")
    tree = git(repo, "rev-parse", "HEAD^{tree}").strip()
    rc, out = shape(repo, base)
    assert rc == 1, out
    assert failed(out, "test-ratio") and "WARN prod-copy:" in out and tree in out, out
    rc, out = shape(repo, base, "--tests-requested")
    assert rc == 0 and "WARN test-ratio:" in out, out


def test_shape_review_gap(branch):
    repo, base = branch
    (repo / "pkg" / "mod.py").write_text("def load(rules):\n    return list(rules)\n", encoding="utf-8")
    git(repo, "commit", "-q", "-am", "head")
    hour_ago = (datetime.datetime.now(datetime.timezone.utc) - datetime.timedelta(hours=1)).isoformat()
    rc, out = shape(repo, base, "--last-review", hour_ago)
    assert rc == 0 and "INFO review-gap:" in out and not failed(out, "review-gap"), out
    two_days = (datetime.datetime.now(datetime.timezone.utc) - datetime.timedelta(hours=48)).isoformat()
    rc, out = shape(repo, base, "--last-review", two_days)
    assert rc == 0, out


def test_bad_arguments_exit_2(tmp_path):
    proc = subprocess.run([sys.executable, SCRIPT, "--kind", "shape"], capture_output=True, text=True)
    assert proc.returncode == 2


def test_linguistic_findings_are_warnings(tmp_path):
    spacy = pytest.importorskip("spacy")
    try:
        spacy.load("en_core_web_sm")
    except OSError:
        pytest.skip("en_core_web_sm is not installed")
    text = GOOD_PR.replace("It now reloads", "Additionally, it now reloads")
    rc, out = check(tmp_path, "pr-body", text, "--repo", REPO, "--title", TITLE, linguistics=True)
    assert rc == 0, out
    assert "WARN W6 discourse_marker:" in out, out


def test_crlf_fenced_code_and_package_names_in_folds_pass(tmp_path):
    fold = "<details><summary>After</summary>\r\n\r\n```sh\r\n# comment\r\nopus-1.5.1-1.fc41\r\n```\r\n</details>"
    body = GOOD_PR.replace(FOLD, fold).replace("\n", "\r\n")
    rc, out = pr(tmp_path, body)
    assert rc == 0, out


def test_perf_pr_allows_ksm_statement(tmp_path):
    body = GOOD_PR.replace("Record:", "KSM was off in dom0. Record:")
    rc, out = pr(tmp_path, body, title="Avoid redundant scan [perf:mid]")
    assert rc == 0, out


def test_issue_heading_level_and_pr_short_issue_ref_and_aws_case(tmp_path):
    bad_issue = GOOD_ISSUE.replace("### ", "## ")
    rc, out = check(tmp_path, "issue", bad_issue, "--repo", "QubesOS/qubes-issues",
                    "--title", "App Menu fails [bug:mid]")
    assert rc == 1 and failed(out, "template"), out
    rc, out = pr(tmp_path, GOOD_PR.replace("Fixes QubesOS/qubes-issues#12345", "Related to #3498"))
    assert rc == 1 and failed(out, "issue-ref"), out
    rc, out = pr(tmp_path, GOOD_PR.replace("Record:", "Ran on an AWS host. Record:"))
    assert rc == 1 and failed(out, "internal"), out


def test_shape_small_fix_moderate_tests_warns_not_fails(branch):
    repo, base = branch
    (repo / "pkg" / "mod.py").write_text("def load(rules):\n    if not rules:\n        return []\n    return rules\n", encoding="utf-8")
    tests = "".join("def test_case_%d():\n    assert load([%d]) == [%d]\n\n" % (i, i, i) for i in range(35))
    (repo / "tests" / "test_mod.py").write_text(tests, encoding="utf-8")
    git(repo, "commit", "-q", "-am", "head")
    rc, out = shape(repo, base)
    assert rc == 0 and "WARN test-ratio:" in out, out


def test_pr_bare_testing_prose_warns_while_bold_testing_spoiler_passes(tmp_path):
    rc, out = pr(tmp_path, GOOD_PR)
    assert rc == 0 and "WARN testing-visible:" not in out, out
    bare = GOOD_PR.replace(TEST_FOLD, "Tested on Qubes OS 4.3.2 with the rebuilt package. Record: https://example.org/proof")
    rc2, out2 = pr(tmp_path, bare)
    assert rc2 == 0 and "WARN testing-visible:" in out2, out2
    sec_pr = "\n\n".join([SEC_OPENING, "The daemon now validates the flag.", TEST_FOLD, FOLD, MODELS, DISCLOSURE]) + "\n"
    rc3, out3 = pr(tmp_path, sec_pr, title="Reject forged frame flags [sec:mid]")
    assert rc3 == 0 and "WARN testing-visible:" not in out3, out3
