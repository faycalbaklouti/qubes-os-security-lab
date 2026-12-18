"""Tests for work_sync.py's address scrub by kind, the scan before each push and before any commit of a run, the stop on
a commit that another tool left unpushed, UNDO and the exclusion list, on the local tracker that test_work_sync_frozen.py
builds. Every address, token and path here is made up and joined at run time, so that this file scans and scrubs clean
when it is published."""
import contextlib
import io
import json
import os
import pathlib
import re
from unittest import mock

# As in test_work_sync_frozen.py: the helpers come before work_sync, whose import puts the live ledger first on sys.path.
from test_work_sync import OWN, write
from test_work_sync_frozen import COST, OLD_RULE, OUTSIDE, Tracker, git, timed_out
import work_sync

DOT, COLON = ".", ":"
PUBLIC, PUBLIC6 = DOT.join(("5", "6", "7", "8")), COLON.join(("2a00", "1", "2", "3", "", "4"))  # made-up public ones
FULL6 = COLON.join(("2a00", "1", "2", "3", "4", "5", "6", "7"))  # a made-up public one with all eight groups
REGION = "\\.".join(("", "eu-central-1", "compute", "amazonaws", "com"))  # an EC2 name's domain, its dots escaped
EC2_NAME = "ec2-" + PUBLIC.replace(DOT, "-") + REGION.replace("\\", "")  # a public EC2 host name in full
PRIVATE_EC2 = "ip-" + "-".join(("172", "31", "1", "2"))  # an EC2 host name with a made-up address of a default VPC
TOKEN = "sy" + "t_" + "q" * 24  # a made-up Matrix token: the scan knows its shape, the mirror's credential rules don't
# Stand-ins for gate_push.py. One refuses the push, after noting how many commits the checkout holds ahead of its origin
# and what is left to stage; the other pushes those commits, after committing what there is to stage, if anything.
REFUSE = """import subprocess, sys
def git(*args):
    return subprocess.run(["git", "-C", {trk!r}, *args], check=True, capture_output=True, text=True).stdout
with open({seen!r}, "w") as fh:
    fh.write(git("rev-list", "--count", "origin/main..HEAD") + git("status", "--porcelain"))
sys.exit(1)
"""
PUSH_AHEAD = """import subprocess, sys
def git(*args):
    return subprocess.run(["git", "-C", {trk!r}, *args], check=True, capture_output=True, text=True).stdout
git("add", "-A")
if git("status", "--porcelain"):
    git("commit", "-qm", sys.argv[1])
git("push", "-q", "origin", "HEAD:main")
print("PUSHED_COMMIT:", git("rev-parse", "HEAD").strip())
"""


class WorkSyncScanTest(Tracker):
    def setUp(self):
        super().setUp()
        self.publish({"work/LANE-A/NOTES.md": "older work\n"})  # what an earlier run pushed

    def run_with(self, exclusions=None, args=()):
        """main() with an exclusion list of these lines, or with no list at all."""
        if exclusions is not None:
            write(self.tmp, "work_sync.exclude", "".join(line + "\n" for line in exclusions))
        with mock.patch.object(work_sync, "EXCLUDE", pathlib.Path(self.tmp, "work_sync.exclude"), create=True):
            return self.run_main(args=args)

    def only_removal(self):
        """work/ as a run leaves it but for one path on the exclusion list, so that removing it is the run's only change;
        returns the exclusion list."""
        self.publish({"work/README.md": work_sync.README, "work/LANE-A/NOTES.md": "genuine work\n",
                      "work/LANE-X/SUMMARY.md": "an older copy\n"})
        return ["LANE-X/SUMMARY.md  # a made-up reason"]

    def commit_of_another_tool(self):
        """A commit that another tool made in the tracker checkout and left unpushed; returns its id as git prints it."""
        write(self.trk, "notes/other-tool.md", "made-up notes of another tool\n")
        for args in (("add", "-A"), ("commit", "-qm", "another tool's commit, not pushed")):
            git("-C", self.trk, *args)
        return git("-C", self.trk, "rev-parse", "HEAD")

    def test_a_public_address_goes_in_every_form_a_lane_writes_it_in(self):
        forms = {  # a line of a lane file, and the line that work/ gets
            "plain": (f"reached {PUBLIC} at noon", "reached <public-ip> at noon"),
            "escaped": ("\\b" + PUBLIC.replace(DOT, "\\.") + "\\b", "\\b<public-ip>\\b"),
            "doubly-escaped": ('"' + PUBLIC.replace(DOT, "\\\\.") + '"', '"<public-ip>"'),
            "ec2-name": ("ec2-" + PUBLIC.replace(DOT, "-") + REGION, "ec2-<public-ip>" + REGION),
            "escaped-ec2-name": ("ec2\\-" + PUBLIC.replace(DOT, "\\-"), "ec2\\-<public-ip>"),
            "ipv6": (f"via [{PUBLIC6}]:443", "via [<public-ip>]:443"),
            "escaped-ipv6": ("\\b" + PUBLIC6 + "\\b", "\\b<public-ip>\\b"),
            "ipv6-in-escapes": ("\\n" + PUBLIC6 + "\\n", "\\n<public-ip>\\n"),
            "ipv6-then-colon": (f"at {FULL6}: ok", "at <public-ip>: ok"),
            "compressed-ipv6-then-colon": (f"at {PUBLIC6}: ok", "at <public-ip>: ok"),
            "ipv6-then-three-colons": ("at " + COLON.join(("2a00", "1", "2", "3")) + "::: ok", "at <public-ip>: ok"),
        }
        for form, (line, _) in forms.items():
            write(self.root, f"LANE-V/{form}.md", line + "\n")
        rc, out = self.run_with()
        self.assertEqual(rc, 0, out)
        pushed = self.pushed("work/LANE-V")
        for form, (_, expected) in forms.items():
            with self.subTest(form=form):
                self.assertEqual(pushed.get(f"{form}.md"), expected + "\n")

    def test_addresses_that_are_not_public_and_the_public_dns_resolvers_stay(self):
        values = [DOT.join(parts) for parts in (
            ("10", "1", "2", "3"), ("172", "16", "0", "1"), ("192", "168", "1", "1"), ("127", "0", "0", "1"),
            ("169", "254", "1", "1"), ("100", "64", "0", "1"), ("192", "0", "2", "1"), ("198", "51", "100", "1"),
            ("203", "0", "113", "1"), ("198", "18", "0", "1"), ("240", "0", "0", "1"), ("224", "0", "0", "251"),
            ("239", "255", "255", "250"), ("1", "1", "1", "1"), ("1", "0", "0", "1"), ("8", "8", "8", "8"),
            ("8", "8", "4", "4"), ("9", "9", "9", "9"))]
        values += [COLON.join(parts) for parts in (
            ("2001", "db8", "", "1"), ("2606", "4700", "4700", "", "1111"), ("2606", "4700", "4700", "", "1001"),
            ("2001", "4860", "4860", "", "8888"), ("2001", "4860", "4860", "", "8844"), ("2620", "fe", "", "fe"),
            ("2620", "fe", "", "9"))]
        text = "".join(f"server {value} answered\n" for value in values)
        write(self.root, "LANE-K/trace.md", text)
        rc, out = self.run_with()
        self.assertEqual((rc, self.pushed("work/LANE-K")), (0, {"trace.md": text}), out)

    def test_numbers_that_cannot_be_public_addresses_stay(self):
        lines = ["python3-xen-" + DOT.join(("4", "19", "6", "9")) + ".fc41",  # a release after the version
                 "firmware " + DOT.join(("4", "19", "6", "9", "1")),  # five parts
                 "build v" + DOT.join(("4", "19", "6", "9")),  # a letter before it
                 "tor " + DOT.join(("0", "4", "8", "13")),  # not a public address
                 "kernel-" + DOT.join(("4", "14", "2", "1")) + "-1",  # a value that the scan accepts
                 "oid " + DOT.join(("1", "3", "6", "1", "4", "1", "311", "21", "7")),
                 "counter " + DOT.join(("1", "2", "300", "4")) + " and ec2-" + "-".join(("1", "2", "300", "4")),
                 "node ec2-" + "-".join(("5", "6", "7", "8", "9")),  # five parts in the dashed form
                 "nine groups " + COLON.join((FULL6, "8"))]
        text = "".join(line + "\n" for line in lines)
        write(self.root, "LANE-N/versions.md", text)
        rc, out = self.run_with()
        self.assertEqual((rc, self.pushed("work/LANE-N")), (0, {"versions.md": text}), out)

    def test_a_four_part_version_the_scan_would_report_goes_as_a_version_after_a_version_word(self):
        lines = {"Whonix " + DOT.join(("17", "2", "8", "5")) + " runs": "Whonix <version> runs",
                 "build " + DOT.join(("4", "19", "6", "9")) + " done": "build <public-ip> done"}
        write(self.root, "LANE-W/versions.md", "".join(line + "\n" for line in lines))
        rc, out = self.run_with()
        self.assertEqual((rc, self.pushed("work/LANE-W")),
                         (0, {"versions.md": "".join(line + "\n" for line in lines.values())}), out)

    def test_a_frozen_python_source_loses_its_addresses_and_keeps_its_other_lines(self):
        lines = {  # a line of an older ops_sync.py in a copy of the export, and the line it gets
            "escaped": ("    (r'\\b" + PUBLIC.replace(DOT, "\\.") + "\\b', 'x'),", "    (r'\\b<public-ip>\\b', 'x'),"),
            "plain": (f"LAB = '{PUBLIC}'", "LAB = '<public-ip>'"),
            "doubly-escaped": ('PATTERN = "' + PUBLIC.replace(DOT, "\\\\.") + '"', 'PATTERN = "<public-ip>"'),
            "ec2-name": ("HOST = 'ec2-" + PUBLIC.replace(DOT, "-") + "'", "HOST = 'ec2-<public-ip>'"),
            "ipv6": (f"V6 = '{PUBLIC6}'", "V6 = '<public-ip>'"),
            "ours": (f"OURS = '{OWN}'", "OURS = '<host-ip>'"),
            "another rule": (OLD_RULE.rstrip("\n"), OLD_RULE.rstrip("\n")),
        }
        self.publish({"work/ops-stage/ops/tools/ops_sync.py": "".join(old + "\n" for old, _ in lines.values())})
        rc, out = self.run_with()
        self.assertEqual(rc, 0, out)
        self.assertEqual(self.pushed("work/ops-stage/ops/tools"),
                         {"ops_sync.py": "".join(new + "\n" for _, new in lines.values())})

    def test_a_frozen_python_source_loses_its_cloud_host_names_so_the_scan_passes(self):
        head = self.head()
        cases = {  # a line of a Python source in a copy of the export, and the line that work/ gets
            "public ec2 name": (f"NAME = '{EC2_NAME}'", "NAME = '<cloud-host>'"),
            "escaped private ec2 name": (f"RX = r'\\b{PRIVATE_EC2}\\b' and '{PUBLIC}'",
                                         "RX = r'\\b<cloud-host>\\b' and '<public-ip>'"),
            "private ec2 name": (f"LAB = '{PRIVATE_EC2} and {PUBLIC}'", "LAB = '<cloud-host> and <public-ip>'"),
        }
        for label, (old, new) in cases.items():
            with self.subTest(line=label):
                self.restore(head)
                self.publish({"work/ops-stage/ops/tools/lab.py": old + "\n"})
                rc, out = self.run_with()
                self.assertEqual((rc, self.pushed("work/ops-stage/ops/tools")), (0, {"lab.py": new + "\n"}), out)

    def test_a_run_scans_only_what_it_adds_or_changes_and_pushes_when_that_is_clean(self):
        self.publish(OUTSIDE)  # work/LANE-Z/NOTES.md holds a cost and our address, and no run changes it
        rc, out = self.run_with()
        self.assertEqual(rc, 0, out)
        self.assertRegex(out, r"(?m)^WORK-SYNC-SCAN scanned 2 text files under work/ at [0-9a-f]{40}: 0 hits$")
        self.assertEqual(self.pushed("work/LANE-A"), {"NOTES.md": "genuine work\n"})

    def test_a_hit_in_what_a_run_changes_stops_the_push_and_names_only_its_kind_and_place(self):
        head, lab = self.head(), self.remote

        def own_rule_missed(cmd, inp=None, timeout=300):
            """The lab host, with the mirror's rule for our addresses matching nothing, as if the scrub had missed one."""
            if cmd.startswith("nice -n 10 python3 -c "):
                inp = json.dumps(dict(json.loads(inp), own="(?!)"))
            return lab(cmd, inp, timeout)
        cases = {  # the lane file, the value in it, the stand-in for the lab host and the kind the scan reports
            "token": ("LANE-T/notes.md", TOKEN, lab, "matrix-token"),
            "our address": ("LANE-O/notes.md", OWN, own_rule_missed, "own-address"),
        }
        for label, (rel, value, remote, kind) in cases.items():
            with self.subTest(hit=label):
                self.restore(head)
                write(self.root, rel, f"seen {value} here\n")
                self.remote = remote
                try:
                    rc, out = self.run_with()
                finally:
                    del self.remote
                    os.remove(os.path.join(self.root, rel))
                self.assertEqual((rc, git("-C", self.trk, "status", "--porcelain"), self.head()), (1, "", head), out)
                self.assertRegex(out, rf"(?m)^WORK-SYNC-FAIL scan \(work/ restored\): {kind}\twork/{re.escape(rel)}:1 ")
                self.assertNotIn(value, out)

    def test_a_run_that_only_removes_paths_commits_them_and_the_gate_pushes_that_commit(self):
        exclusions = self.only_removal()
        write(self.tmp, "push.py", PUSH_AHEAD.format(trk=self.trk))
        rc, out = self.run_with(exclusions)
        self.assertEqual((rc, set(self.pushed("work"))), (0, {"README.md", "LANE-A/NOTES.md"}), out)
        self.assertEqual(git("-C", self.trk, "rev-parse", "HEAD").strip(), self.head())

    def test_a_refused_push_of_a_run_that_only_removes_paths_leaves_no_commit_ahead(self):
        exclusions, seen = self.only_removal(), os.path.join(self.tmp, "seen")
        head = self.head()
        write(self.tmp, "push.py", REFUSE.format(trk=self.trk, seen=seen))
        rc, out = self.run_with(exclusions)
        with open(seen, encoding="utf-8") as fh:
            self.assertEqual(fh.read(), "1\n", out)  # the gate started on one commit ahead, with nothing left to stage
        self.assertEqual((rc, git("-C", self.trk, "status", "--porcelain"), self.head()), (1, "", head), out)
        self.assertEqual(git("-C", self.trk, "rev-parse", "HEAD"), git("-C", self.trk, "rev-parse", "origin/main"))
        self.assertRegex(out, r"(?m)^WORK-SYNC-FAIL gate \(work/ restored\): ")

    def test_a_run_that_only_removes_paths_passes_the_scan_before_it_commits_them(self):
        exclusions, lab, ahead = self.only_removal(), self.remote, []

        def noting_the_scan(cmd, inp=None, timeout=300):
            """The lab host, noting how many commits the checkout holds ahead of its origin as the scan starts."""
            if cmd == work_sync.GATE_SCAN:
                ahead.append(git("-C", self.trk, "rev-list", "--count", "origin/main..HEAD").strip())
            return lab(cmd, inp, timeout)
        write(self.tmp, "push.py", PUSH_AHEAD.format(trk=self.trk))
        self.remote = noting_the_scan
        try:
            rc, out = self.run_with(exclusions)
        finally:
            del self.remote
        self.assertEqual((rc, ahead), (0, ["0"]), out)  # one scan, with the run's own commit not made yet
        self.assertRegex(out, r"(?m)^WORK-SYNC-SCAN scanned 0 text files under work/ at [0-9a-f]{40}: 0 hits$")

    def test_a_hit_in_a_file_that_a_run_changes_beside_a_removal_stops_the_run_at_the_scan(self):
        exclusions, seen = self.only_removal(), os.path.join(self.tmp, "seen")
        head = self.head()
        write(self.root, "LANE-A/NOTES.md", f"seen {TOKEN} here\n")  # its published copy changes in the same run
        write(self.tmp, "push.py", REFUSE.format(trk=self.trk, seen=seen))
        rc, out = self.run_with(exclusions)
        self.assertEqual((rc, os.path.exists(seen), git("-C", self.trk, "status", "--porcelain"), self.head()),
                         (1, False, "", head), out)  # the gate never ran, and work/ is as it was
        self.assertEqual(git("-C", self.trk, "rev-parse", "HEAD"), git("-C", self.trk, "rev-parse", "origin/main"))
        self.assertRegex(out, r"(?m)^WORK-SYNC-FAIL scan \(work/ restored\): matrix-token\twork/LANE-A/NOTES\.md:1 ")
        self.assertNotIn(TOKEN, out)

    def test_a_run_that_removes_and_changes_paths_leaves_every_change_for_the_gate_to_stage(self):
        exclusions, seen = self.only_removal(), os.path.join(self.tmp, "seen")
        head = self.head()
        write(self.root, "LANE-A/NOTES.md", "newer work\n")  # its published copy changes in the same run
        write(self.tmp, "push.py", REFUSE.format(trk=self.trk, seen=seen))
        rc, out = self.run_with(exclusions)
        with open(seen, encoding="utf-8") as fh:  # no commit ahead, so the gate stages both paths itself
            self.assertEqual(fh.read(), "0\n M work/LANE-A/NOTES.md\n D work/LANE-X/SUMMARY.md\n", out)
        self.assertEqual((rc, git("-C", self.trk, "status", "--porcelain"), self.head()), (1, "", head), out)

    def test_a_commit_another_tool_left_unpushed_stops_the_run_before_it_changes_anything(self):
        seen, head = os.path.join(self.tmp, "seen"), self.head()
        other = self.commit_of_another_tool()
        write(self.tmp, "push.py", REFUSE.format(trk=self.trk, seen=seen))
        rc, out = self.run_with()
        self.assertEqual((rc, os.path.exists(seen), [s for s in self.steps if s in ("rsync", "frozen")]), (1, False, []),
                         out)  # neither the gate nor a step that writes to work/ ran
        self.assertIn("WORK-SYNC-SKIP: the tracker checkout has unpushed commits this run did not make; nothing touched",
                      out.splitlines())
        self.assertEqual((git("-C", self.trk, "status", "--porcelain"), git("-C", self.trk, "rev-parse", "HEAD"),
                          self.head()), ("", other, head), out)

    def test_undo_puts_the_checkout_back_at_the_commit_the_run_recorded(self):
        # A run that goes on records origin/main (main() stops on a commit ahead of it), so UNDO gets a record that names
        # another commit here: the commit that another tool left unpushed stays, and only the run's own work goes.
        start = self.commit_of_another_tool()
        write(self.trk, git("-C", self.trk, "rev-parse", "--git-path", work_sync.START).strip(), start)
        for args in (("rm", "-q", "work/LANE-A/NOTES.md"), ("commit", "-qm", "the run's own commit")):
            git("-C", self.trk, *args)
        write(self.trk, "work/README.md", work_sync.README)  # what the run's rsync wrote, not committed
        out = io.StringIO()
        with mock.patch.object(work_sync, "aws", side_effect=self.remote), contextlib.redirect_stdout(out):
            rc = work_sync.failed("gate", "a made-up refusal", re.compile("(?!)"))
        self.assertEqual((rc, git("-C", self.trk, "rev-parse", "HEAD"), git("-C", self.trk, "status", "--porcelain")),
                         (1, start, ""), out.getvalue())
        self.assertEqual(out.getvalue(), "WORK-SYNC-FAIL gate (work/ restored): a made-up refusal\n")

    def test_undo_without_a_usable_record_fails_and_resets_nothing(self):
        record = os.path.join(self.trk, git("-C", self.trk, "rev-parse", "--git-path", work_sync.START).strip())
        said = "WORK-SYNC-FAIL gate (work/ NOT restored, reset the tracker checkout by hand): a made-up refusal\n"
        codes = []

        def noting(cmd, inp=None, timeout=300):
            """The lab host, noting the exit status of each command."""
            done = self.remote(cmd, inp, timeout)
            codes.append(done.returncode)
            return done

        def state():
            """HEAD, the index, and every file in work/ with its text."""
            files = {os.path.relpath(os.path.join(d, f), self.work): open(os.path.join(d, f), encoding="utf-8").read()
                     for d, _, names in os.walk(self.work) for f in names}
            return git("-C", self.trk, "rev-parse", "HEAD"), git("-C", self.trk, "ls-files", "--stage"), files
        for label, text in (("missing", None), ("empty", "")):
            with self.subTest(record=label):
                # What a failed run leaves: its own commit, a file it staged and changed again, and a new file in work/.
                for args in (("reset", "-q", "--hard", "origin/main"), ("clean", "-fdq", "--", "work"),
                             ("rm", "-q", "work/LANE-A/NOTES.md"), ("commit", "-qm", "the run's own commit")):
                    git("-C", self.trk, *args)
                write(self.trk, "work/LANE-B/NOTES.md", "staged work\n")
                git("-C", self.trk, "add", "work/LANE-B/NOTES.md")
                write(self.trk, "work/LANE-B/NOTES.md", "changed after it was staged\n")
                write(self.trk, "work/README.md", work_sync.README)
                if os.path.exists(record):
                    os.remove(record)
                if text is not None:
                    write(self.trk, os.path.relpath(record, self.trk), text)
                before, out = state(), io.StringIO()
                codes.clear()
                with mock.patch.object(work_sync, "aws", side_effect=noting), contextlib.redirect_stdout(out):
                    rc = work_sync.failed("gate", "a made-up refusal", re.compile("(?!)"))
                self.assertEqual((rc, [code != 0 for code in codes], out.getvalue(), state()), (1, [True], said, before))

    def test_a_dry_run_scans_work_as_published_and_changes_nothing(self):
        self.publish(OUTSIDE)
        head = self.head()
        rc, out = self.run_with(args=("--dry-run",))
        self.assertEqual((rc, git("-C", self.trk, "status", "--porcelain"), self.head(), os.path.exists(self.stage)),
                         (1, "", head, False), out)
        self.assertEqual([line for line in out.splitlines() if line.startswith("WORK-SYNC-SCAN ")],
                         ["WORK-SYNC-SCAN cost-figure\twork/LANE-Z/NOTES.md:1",
                          "WORK-SYNC-SCAN own-address\twork/LANE-Z/NOTES.md:1",
                          "WORK-SYNC-SCAN scanned 2 text files under work/ at origin/main: 2 hits"])
        for value in (COST, OWN):
            self.assertNotIn(value, out)

    def test_a_dry_run_whose_scan_times_out_says_so_and_fails(self):
        self.lost = (work_sync.DRY_SCAN, timed_out)
        rc, out = self.run_with(args=("--dry-run",))
        self.assertEqual(rc, 1, out)
        self.assertIn("WORK-SYNC-SCAN timed out after 1800 s", out.splitlines())

    def test_a_path_on_the_exclusion_list_is_neither_mirrored_nor_kept(self):
        for rel in ("LANE-X/SUMMARY.md", "LANE-X/NOTES.md", "LANE-G/a-draft.md", "LANE-G/deep/b-draft.md", "LANE-G/keep.md",
                    "LANE-H/a.md", "LANE-H/deep/b.md", "LANE-H2/c.md"):
            write(self.root, rel, "made-up working notes\n")
        self.publish({"work/LANE-X/SUMMARY.md": "an older copy\n", "work/ops-stage/ops/private.md": "an older copy\n",
                      "work/ops-stage/ops/notes.md": "frozen notes\n", "work/LANE-H/old.md": "an older copy\n"})
        rc, out = self.run_with(["LANE-X/SUMMARY.md  # a made-up reason", "LANE-G/*-draft.md  # a made-up reason",
                                 "ops-stage/ops/private.md  # a made-up reason", "LANE-H/  # a made-up reason"])
        self.assertEqual(rc, 0, out)
        self.assertEqual(set(self.pushed("work")), {"README.md", "LANE-A/NOTES.md", "LANE-X/NOTES.md", "LANE-G/keep.md",
                                                    "LANE-H2/c.md", "ops-stage/ops/notes.md"})
        # Inside a copy of the export the step itself removes the path; outside them rsync --delete does it on the lab
        # host, before the step (this test's stand-in for rsync deletes nothing), so only that line is certain.
        self.assertIn("WORK-SYNC-SKIPPED work/ops-stage/ops/private.md: on the exclusion list", out.splitlines())

    def test_an_exclusion_list_that_cannot_be_used_stops_the_run_before_any_lab_step(self):
        path = os.path.join(self.tmp, "work_sync.exclude")
        self.addCleanup(lambda: os.path.exists(path) and os.chmod(path, 0o600))
        cases = {"a line without its reason": "LANE-X/a.md\n", "an absolute path": "/LANE-X/a.md  # a made-up reason\n",
                 "a path outside the lane folders": "../a.md  # a made-up reason\n",
                 "a list that can't be read": "LANE-X/a.md  # a made-up reason\n", "a dangling symlink": None}
        for label, text in cases.items():
            with self.subTest(exclusions=label):
                self.steps.clear()
                if os.path.lexists(path):
                    os.remove(path)
                if text is None:
                    os.symlink(os.path.join(self.tmp, "no-such-list"), path)
                else:
                    write(self.tmp, "work_sync.exclude", text)
                    os.chmod(path, 0 if label == "a list that can't be read" else 0o600)
                with mock.patch.object(work_sync, "EXCLUDE", pathlib.Path(path), create=True), \
                        self.assertRaises(SystemExit):
                    self.run_main()
                self.assertEqual(self.steps, [])
