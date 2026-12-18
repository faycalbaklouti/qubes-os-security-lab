"""Tests for work_sync.py on the copies of the export that work/ already holds. main() runs on a local tracker
repository and its origin, made up here like everything else in this file."""
import contextlib
import io
import json
import os
import re
import shlex
import shutil
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

# Before work_sync: importing it puts the live ledger first on sys.path (ops_sync.py does), and the helpers must come
# from the test_work_sync.py beside this file.
from test_work_sync import AT, MANIFEST, NAMED, OWN, correspondents, run_mirror, write
import work_sync

ops_sync = work_sync.ops_sync
TICK = "`"


def git(*args):
    return subprocess.run(["git", *args], check=True, capture_output=True, text=True).stdout


def connection_lost(cmd, timeout):
    return subprocess.CompletedProcess(cmd, 255, "", "Connection to aws closed.")


def cut_short(cmd, timeout):
    return subprocess.CompletedProcess(cmd, 0, "", "")


def timed_out(cmd, timeout):
    raise subprocess.TimeoutExpired(cmd, timeout)


NOTES_AT = "ops/completion-2026-12-12/ACTIONS.md"  # inside a copy of the export
HANDLE, ORDER, COST = "ab12345" + "-ovh", "order " + "1234" + "56789", "US" + "D 12.50"
# Our address must go first: the version rule would otherwise take "xen" and the address after it.
NOTES = f"Server ordered under {HANDLE}, {ORDER}, {COST} a month, reached at xen {OWN}.\nThe forum thread is public.\n"
SCRUBBED = (NOTES.replace(HANDLE, "<account>").replace(ORDER, "order <order-id>").replace(COST, "<cost>")
            .replace(OWN, "<host-ip>"))
# Files in no frozen copy: one outside work/, and one in work/ that the lab no longer has (the copy that stands in for
# rsync leaves it). Only a step that reaches past its copies changes them.
OUTSIDE = {"ops/outside.md": NOTES, "work/LANE-Z/NOTES.md": NOTES}
# Stand-ins for the hosting account and order number rules, so the test holds with or without them installed; a live
# rule takes the cost.
NEW_RULES = [(re.compile(r"\b[a-z]{2}\d+-ovh\b"), "<account>"), (re.compile(r"\b(order )\d{6,}\b"), r"\1<order-id>")]
LUKS_NOTE = f"unlock it with the LUKS passphrase {TICK}made up 1{TICK} at boot\n"
# An older ops_sync.py wrote its LUKS rule with plain backticks, and today's LUKS rule matches that line.
OLD_RULE = f"    (r'LUKS passphrase {TICK}[^{TICK}]+{TICK}', 'LUKS passphrase (see the boot script on the lab host)'),\n"
SECRET = "made-up-" + "Secret-4711"
PUSH = """import subprocess, sys
def git(*args):
    return subprocess.run(["git", "-C", {trk!r}, *args], check=True, capture_output=True, text=True).stdout
git("add", "-A")
git("commit", "-qm", sys.argv[1])
git("push", "-q", "origin", "HEAD:main")
print("PUSHED_COMMIT:", git("rev-parse", "HEAD").strip())
"""


class Tracker(unittest.TestCase):
    """main() on a local tracker repository and its origin: the lab-side script and the git steps run here, on these
    folders, and a script that commits and pushes stands in for the gate. rsync isn't installed on this workstation, so
    a copy of the staging folder stands in for it; that folder never holds a copy of the export, and MainTest checks
    the filter rules that keep the copies in work/ out of the rsync."""

    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.tmp = tmp.name
        self.root, self.stage, self.trk, self.origin = (os.path.join(tmp.name, d)
                                                        for d in ("runs", "staging", "tracker", "origin.git"))
        self.work = os.path.join(self.trk, "work")
        who = {f"GIT_{role}_{key}": value for role in ("AUTHOR", "COMMITTER")
               for key, value in (("NAME", "test"), ("EMAIL", AT.join(("test", "example.invalid"))))}
        env = mock.patch.dict(os.environ, GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_NOSYSTEM="1", **who)  # no signing
        env.start()
        self.addCleanup(env.stop)
        # The lab: a lane's notes, and the export as ops_sync.py stages it now.
        write(self.root, "LANE-A/NOTES.md", "genuine work\n")
        write(self.root, "ops-stage/ops/FILES.md", MANIFEST)
        write(self.root, "ops-stage/" + NOTES_AT, "the export as it is now\n")
        write(self.root, "ops-stage/ops/completion-2026-12-12/STATUS.md", "a file the older copy doesn't have\n")
        git("init", "-q", "--bare", "-b", "main", self.origin)
        git("clone", "-q", self.origin, self.trk)
        write(self.tmp, "push.py", PUSH.format(trk=self.trk))
        self.names_file = correspondents(self.tmp)
        self.steps, self.lost, self.reported, self.after_frozen = [], (None, None), None, None

    def publish(self, files, links=()):
        """The tracker as earlier runs left it, committed and pushed: files and symlinks by their path in it."""
        for rel, text in files.items():
            write(self.trk, rel, text)
        for rel, target in links:
            os.symlink(target, os.path.join(self.trk, rel))
        self.commit(self.trk)

    def push_from_elsewhere(self, remove, links=()):
        """A push from another clone, which the next run's fast-forward brings into the checkout."""
        other = os.path.join(self.tmp, "other")
        git("clone", "-q", self.origin, other)
        git("-C", other, "rm", "-rq", *remove)
        for rel, target in links:
            os.symlink(target, os.path.join(other, rel))
        self.commit(other)

    @staticmethod
    def commit(clone):
        for args in (("add", "-A"), ("commit", "-qm", "earlier runs"), ("push", "-q", "origin", "HEAD:main")):
            git("-C", clone, *args)

    def remote(self, cmd, inp=None, timeout=300):
        """The lab host, on the folders here. self.reported replaces the copies the mirror reports in work/, and the
        step named in self.lost ends as it says right after the step has run."""
        if cmd.startswith("nice -n 10 python3 -c "):
            args = json.loads(inp)
            self.assertEqual((args["dest"], args["published"]), (work_sync.STAGE, work_sync.TRK + "/work"))
            args.update(dest=self.stage, published=self.work)
            step, done = "frozen" if "frozen" in args else "mirror", run_mirror(self.root, args, shlex.split(cmd)[-1])
            if step == "mirror" and self.reported is not None:
                done.stdout = json.dumps(dict(json.loads(done.stdout), published_stages=self.reported))
            if step == "frozen":
                self.after_frozen = git("-C", self.trk, "status", "--porcelain")  # before any UNDO can hide it
        elif cmd.startswith("rsync "):
            shutil.copytree(self.stage, self.work, dirs_exist_ok=True)
            step, done = "rsync", subprocess.CompletedProcess(cmd, 0, "", "")
        else:
            local = cmd.replace(work_sync.TRK, self.trk)
            step, done = cmd, subprocess.run(["bash", "-c", local], input=inp, capture_output=True, text=True)
        self.steps.append(step)
        failing, ending = self.lost
        return ending(cmd, timeout) if step == failing else done

    def run_main(self, secrets=(), args=()):
        out = io.StringIO()
        with mock.patch.object(work_sync, "aws", side_effect=self.remote), \
                mock.patch.object(work_sync, "GATE", os.path.join(self.tmp, "push.py")), \
                mock.patch.object(work_sync, "LOCK", os.path.join(self.tmp, "lock")), \
                mock.patch.object(ops_sync, "PRIVATE_NAMES_FILE", self.names_file), \
                mock.patch.object(ops_sync, "SCRUB_RE", ops_sync.SCRUB_RE + NEW_RULES), \
                mock.patch.object(ops_sync, "own_pattern", return_value=ops_sync._exact_rx({OWN})), \
                mock.patch.object(work_sync.gate_push, "secret_tokens", return_value=list(secrets)), \
                mock.patch.object(sys, "argv", ["work_sync.py", *args]), contextlib.redirect_stdout(out):
            return work_sync.main(), out.getvalue()

    def pushed(self, top):
        """The files under <top> on the origin's main branch, by their path inside it."""
        names = git("-C", self.origin, "ls-tree", "-r", "--name-only", "main", top).split()
        return {os.path.relpath(n, top): git("-C", self.origin, "show", f"main:{n}") for n in names}

    def head(self):
        return git("-C", self.origin, "rev-parse", "main").strip()

    def restore(self, head):
        """The origin and the checkout back at head, so that each row of a table starts where the first one did."""
        for args in (("push", "-qf", "origin", f"{head}:main"), ("reset", "-q", "--hard", head), ("clean", "-fdq", "--", "work")):
            git("-C", self.trk, *args)

    def assert_stopped_before_writing(self, rc, out, head):
        """The frozen-copy step stopped the run before it changed a tracked file, and work/ is as it was."""
        self.assertEqual((rc, git("-C", self.trk, "status", "--porcelain"), self.head()), (1, "", head), out)
        self.assertEqual([ln for ln in self.after_frozen.splitlines() if not ln.startswith("??")], [])  # wrote nothing
        self.assertRegex(out, r"(?m)^WORK-SYNC-FAIL frozen copies ")


class TrackerTest(Tracker):
    def test_a_frozen_copy_gets_todays_rules_once_and_nothing_else_changes(self):
        self.publish({"work/ops-stage/ops/FILES.md": MANIFEST, "work/ops-stage/" + NOTES_AT: NOTES, **OUTSIDE})
        rc, out = self.run_main()
        self.assertEqual(rc, 0, out)
        self.assertEqual(self.pushed("work/ops-stage"), {"ops/FILES.md": MANIFEST, NOTES_AT: SCRUBBED})
        self.assertEqual({rel: self.pushed(rel)["."] for rel in OUTSIDE}, OUTSIDE)
        head = self.head()
        rc, out = self.run_main()
        self.assertEqual((rc, out.splitlines()[-1], self.head()), (0, "WORK-SYNC-NOCHANGE", head))

    def test_frozen_python_sources_keep_a_line_that_todays_rules_rewrite_beside_them(self):
        self.publish({"work/ops-stage/ops/tools/ops_sync.py": OLD_RULE, "work/ops-stage/ops/tools/legacy.PY": OLD_RULE,
                      "work/ops-stage/ops/tools/NOTES.md": LUKS_NOTE})
        rc, out = self.run_main()
        self.assertEqual(rc, 0, out)
        self.assertEqual(self.pushed("work/ops-stage/ops/tools"), {
            "ops_sync.py": OLD_RULE, "legacy.PY": OLD_RULE,
            "NOTES.md": "unlock it with the LUKS passphrase (see the boot script on the lab host) at boot\n"})

    def test_a_failure_after_the_rescrub_leaves_work_as_it_was(self):
        self.publish({"work/ops-stage/" + NOTES_AT: NOTES})
        status = f"cd {work_sync.TRK} && git status --porcelain -- work"
        head = self.head()
        for self.lost in (("frozen", connection_lost), ("frozen", timed_out), ("frozen", cut_short),
                          (status, connection_lost)):
            with self.subTest(after=self.lost[0].split(" && ")[-1], ending=self.lost[1].__name__):
                self.restore(head)
                rc, out = self.run_main()
                clean = git("-C", self.trk, "status", "--porcelain")
                self.assertEqual((rc, clean, self.head()), (1, "", head), out)
                self.assertIn(" M work/ops-stage/" + NOTES_AT, self.after_frozen.splitlines())  # what was undone
                self.assertRegex(out, r"(?m)^WORK-SYNC-FAIL .*\(work/ restored\)")  # the line the watcher wakes on

    def test_without_frozen_copies_the_run_takes_the_steps_it_took_before(self):
        self.publish({"work/LANE-A/NOTES.md": "older work\n"})
        rc, out = self.run_main()
        self.assertEqual(rc, 0, out)
        self.assertEqual([s for s in self.steps if s in ("mirror", "frozen")], ["mirror"])
        self.assertEqual(self.pushed("work"), {"README.md": work_sync.README, "LANE-A/NOTES.md": "genuine work\n"})

    def test_a_frozen_copy_that_a_fast_forward_turns_into_a_symlink_stops_the_run(self):
        self.publish({"work/ops-stage/" + NOTES_AT: NOTES, **OUTSIDE})
        self.push_from_elsewhere(["work/ops-stage"], links=[("work/ops-stage", os.path.join("..", "ops"))])
        head = self.head()
        self.assert_stopped_before_writing(*self.run_main(), head)

    def test_frozen_entries_that_could_reach_outside_work_stop_the_run(self):
        self.publish(OUTSIDE, links=[("work/up", "..")])
        head = self.head()
        for self.reported in (["../ops"], [os.path.join(self.trk, "ops")], ["."], [""], ["ops-stage/../../ops"],
                              ["up/ops"]):
            with self.subTest(entry=self.reported[0].replace(self.trk, "<checkout>")):
                self.restore(head)
                self.assert_stopped_before_writing(*self.run_main(), head)

    def test_a_symlink_inside_a_frozen_copy_is_never_followed(self):
        link = ("work/ops-stage/ops/link.md", os.path.join("..", "..", "..", "ops", "outside.md"))
        self.publish({"work/ops-stage/" + NOTES_AT: NOTES, **OUTSIDE}, links=[link])
        rc, out = self.run_main()
        self.assertEqual(rc, 0, out)
        self.assertEqual({rel: self.pushed(rel)["."] for rel in (link[0], "ops/outside.md", "work/ops-stage/" + NOTES_AT)},
                         {link[0]: link[1], "ops/outside.md": NOTES, "work/ops-stage/" + NOTES_AT: SCRUBBED})

    def test_a_hard_link_inside_a_frozen_copy_stops_the_run(self):
        write(self.trk, "ops/outside.md", NOTES)
        os.makedirs(os.path.join(self.work, "ops-stage", "ops"))
        os.link(os.path.join(self.trk, "ops", "outside.md"), os.path.join(self.work, "ops-stage", "ops", "linked.md"))
        self.publish({})
        head = self.head()
        self.assert_stopped_before_writing(*self.run_main(), head)

    def test_an_unreadable_folder_inside_a_frozen_copy_stops_the_run(self):
        self.publish({"work/ops-stage/" + NOTES_AT: NOTES})
        sealed = os.path.join(self.work, "ops-stage", "ops", "sealed")
        os.mkdir(sealed, 0)  # TemporaryDirectory resets the mode when it removes it, if UNDO hasn't
        head = self.head()
        rc, out = self.run_main()
        self.assertEqual((rc, git("-C", self.trk, "status", "--porcelain"), self.head()), (1, "", head), out)
        self.assertRegex(out, r"(?m)^WORK-SYNC-FAIL frozen copies .*cannot read")

    def test_a_folder_that_stopped_being_a_copy_of_the_export_is_left_alone(self):
        self.publish({"work/LANE-E/copy/ops/FILES.md": MANIFEST, "work/LANE-E/copy/" + NOTES_AT: NOTES})
        self.push_from_elsewhere(["work/LANE-E/copy/ops/FILES.md"])
        rc, out = self.run_main()
        self.assertEqual((rc, self.pushed("work/LANE-E/copy")), (0, {NOTES_AT: NOTES}), out)

    def test_mail_in_a_frozen_copy_is_removed_and_no_line_names_anyone(self):
        public, private = "Quorvin commented on the public pull request.\n", "Quorvin wrote back.\nHe answered privately.\n"
        state = f"token {SECRET}\n"
        self.publish({"work/ops-stage/ops/tools/mail/send_reply.py": "a mail tool\n", "work/ops-stage/" + NOTES_AT: private,
                      "work/ops-stage/ops/tools/notes.py": "# " + private, "work/ops-stage/ops/quorvin_notes.md": private,
                      "work/ops-stage/ops/mirabel-testwood-state.md": state,
                      "work/ops-stage/ops/completion-2026-12-12/STATUS.md": public})
        rc, out = self.run_main(secrets=[SECRET])
        self.assertEqual((rc, self.pushed("work/ops-stage")), (0, {"ops/completion-2026-12-12/STATUS.md": public,
                                                                    "ops/mirabel-testwood-state.md": state}), out)
        self.assertEqual(sorted(ln for ln in out.splitlines() if ln.startswith("WORK-SYNC-SKIPPED work/")), sorted([
            f"WORK-SYNC-SKIPPED work/ops-stage/{NOTES_AT}: private mail",
            "WORK-SYNC-SKIPPED work/ops-stage/ops/tools/notes.py: private mail",
            "WORK-SYNC-SKIPPED work/ops-stage/ops/<name>_notes.md: private mail",
            "WORK-SYNC-SKIPPED work/ops-stage/ops/<name>-state.md: exact secret value"]))
        self.assertNotRegex(out, NAMED)

    def test_a_failure_line_about_a_frozen_copy_hides_a_correspondents_name(self):
        self.publish({"work/ops-stage/" + NOTES_AT: NOTES})
        os.mkdir(os.path.join(self.work, "ops-stage", "ops", "quorvin_folder"), 0)  # unreadable, so the step stops
        rc, out = self.run_main()
        self.assertEqual(rc, 1, out)
        self.assertRegex(out, r"(?m)^WORK-SYNC-FAIL frozen copies .*cannot read \S+/ops-stage/ops/<name>_folder \(")
        self.assertNotRegex(out, NAMED)

    def test_a_frozen_file_that_still_holds_a_secret_is_left_as_it_is_and_listed(self):
        state = f"token {SECRET}, {COST}\n"
        self.publish({"work/ops-stage/ops/state.md": state})
        rc, out = self.run_main(secrets=[SECRET])
        self.assertEqual((rc, self.pushed("work/ops-stage")), (0, {"ops/state.md": state}), out)
        self.assertIn("WORK-SYNC-SKIPPED work/ops-stage/ops/state.md: exact secret value", out.splitlines())


if __name__ == "__main__":
    unittest.main()
