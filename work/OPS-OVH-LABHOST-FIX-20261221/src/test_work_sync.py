"""Tests for work_sync.py: its mirror runs on made-up lab and receiver folders, and stand-ins replace every other
remote step."""
import contextlib
import io
import json
import os
import re
import shlex
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

import work_sync

ops_sync = work_sync.ops_sync
DOT, AT = ".", "@"
OWN = DOT.join(("10", "99", "254", "254"))
HOST = "ip-" + "-".join(("10", "99", "255", "255"))
ROOT_LINE = "ROOT = '/srv/qubes-lab/runs/completion-20261212'"
MANIFEST = ops_sync.manifest({"ops/x.md": "workstation `x`"}, {})
# Made-up people "we wrote to by private mail", as a correspondents list would name them; never real ones. A shorter
# name comes first, so that a pattern that doesn't try the longest name first would show part of one.
PEOPLE = ["Mirabel", "Mirabel Testwood", "Quorvin"]
NAMED = "(?i)quorvin|mirabel|testwood"  # any part of a made-up name, in output that must name no one
NEVER = "(?!)"  # a pattern that matches nothing


def write(root, rel, text):
    path = os.path.join(root, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(text)


def correspondents(folder):
    """A correspondents list like ~/.config/qubes-private-correspondents, with the made-up names, mode 600."""
    write(folder, "correspondents", "# made up\n" + "\n".join(PEOPLE) + "\n")
    os.chmod(os.path.join(folder, "correspondents"), 0o600)
    return os.path.join(folder, "correspondents")


def run_mirror(root, args, script=work_sync.MIRROR):
    """Runs the mirror script the way the lab host does, on root instead of the lab's run folder."""
    local = script.replace(ROOT_LINE, f"ROOT = {root!r}")
    assert local != script
    return subprocess.run([sys.executable, "-c", local], input=json.dumps(args), capture_output=True, text=True)


def mirror(root, dest, published, drop=()):
    name_rx, name_mask = work_sync.name_patterns(PEOPLE)
    args = {"scrub": [[rx.pattern, rep] for rx, rep in ops_sync.SCRUB_RE], "own": ops_sync._exact_rx({OWN}).pattern,
            "ops_stage": os.path.join(root, "ops-stage"), "stage_mark": ops_sync.MANIFEST_TITLE,
            "published": published, "secrets": [], "dry": False, "readme": "readme\n", "dest": dest,
            "name_rx": name_rx, "name_mask": name_mask, "mail_words": work_sync.MAIL_WORDS,
            # The address pass and the exclusion list, which test_work_sync_scan.py drives through main(), do nothing here.
            "version_rule": NEVER, "address_shapes": {"ipv4": NEVER, "ipv6": NEVER}, "address_allowed": [], "exclude": [],
            "host_rules": []}
    for key in drop:
        del args[key]
    return run_mirror(root, args)


def mirrored(dest):
    return {os.path.relpath(os.path.join(d, f), dest) for d, _, names in os.walk(dest) for f in names}


class MirrorTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root, self.dest, self.published = (os.path.join(tmp.name, d) for d in ("runs", "dest", "published"))
        escaped = OWN.replace(DOT, "\\" + DOT)
        write(self.root, "LANE-A/NOTES.md", f"lab {OWN}, regex \\b{escaped}\\b, prompt ubuntu{AT}{HOST}:~$\n")
        write(self.root, ".extra-scrub-ips", OWN + "\n")
        write(self.root, "ops-stage/ops/FILES.md", MANIFEST)
        write(self.root, "ops-stage/skills/x/SKILL.md", "a staged skill\n")
        write(self.root, "LANE-B/README.md", "genuine work\n")
        write(self.root, "LANE-B/copy/ops/FILES.md", MANIFEST)
        write(self.root, "LANE-B/copy/skills/y.md", "a copied skill\n")
        write(self.root, "LANE-C/ops/FILES.md", "# Notes on what the ops folder holds\n")
        write(self.root, "LANE-C/ops/notes.md", "genuine notes\n")
        write(self.root, "LANE-D/ops-stage/skills/z.md", "part of an older stage copy\n")
        write(self.dest, "ops-stage/skills/old.md", "mirrored by an older run\n")
        # The receiver's work/ folder, which the mirror only reads to report the copies of the export there.
        write(self.published, "ops-stage/skills/old.md", "published by an older run\n")
        write(self.published, "LANE-E/copy/ops/FILES.md", MANIFEST)
        write(self.published, "LANE-C/ops/FILES.md", "# Notes on what the ops folder holds\n")

    def test_mirror_scrubs_our_addresses_and_leaves_out_every_export_copy(self):
        p = mirror(self.root, self.dest, self.published)
        self.assertEqual(p.returncode, 0, p.stderr)
        stats = json.loads(p.stdout.splitlines()[-1])
        self.assertEqual(set(stats["stages"]), {"ops-stage", os.path.join("LANE-B", "copy"), os.path.join("LANE-D", "ops-stage")})
        self.assertEqual(set(stats["published_stages"]), {"ops-stage", os.path.join("LANE-E", "copy")})
        self.assertEqual(mirrored(self.dest), {"README.md", "LANE-A/NOTES.md", "LANE-B/README.md",
                                               "LANE-C/ops/FILES.md", "LANE-C/ops/notes.md"})
        with open(os.path.join(self.dest, "LANE-A", "NOTES.md"), encoding="utf-8") as fh:
            notes = fh.read()
        self.assertNotIn(OWN, notes.replace("\\", ""))
        self.assertNotIn(HOST, notes)
        self.assertEqual(notes.count("<host-ip>"), 2)
        self.assertIn("<cloud-host>", notes)

    def test_mirror_does_not_run_without_our_addresses(self):
        p = mirror(self.root, self.dest, self.published, drop=("own",))
        self.assertNotEqual(p.returncode, 0)
        self.assertEqual(mirrored(self.dest), {"ops-stage/skills/old.md"})

    def test_mirror_does_not_run_without_the_correspondents(self):
        for key in ("name_rx", "name_mask", "mail_words"):
            with self.subTest(missing=key):
                p = mirror(self.root, self.dest, self.published, drop=(key,))
                self.assertNotEqual(p.returncode, 0)
                self.assertEqual(mirrored(self.dest), {"ops-stage/skills/old.md"})

    def test_mirror_leaves_out_every_path_with_mail_in_a_name(self):
        mail = {"COUNCIL/MAIL-QUORVIN-X/PLAN.md", "COUNCIL/MAIL-QUORVIN-X/round-1/critic.md", "JQ-MAIL-4/notes.md",
                "JUDGE-QUEUE/items/MAIL-QUORVIN-2.json", "JUDGE-QUEUE/done/quorvin-mail-3.md",
                "JUDGE-QUEUE/verdicts/x-Mail.json", "LANE-F/email-draft.md"}
        for rel in mail | {"JUDGE-QUEUE/items/job-5.json"}:
            write(self.root, rel, "a note\n")
        self.assertEqual(mirror(self.root, self.dest, self.published).returncode, 0)
        self.assertEqual(mirrored(self.dest) & (mail | {"JUDGE-QUEUE/items/job-5.json"}), {"JUDGE-QUEUE/items/job-5.json"})

    def test_mirror_leaves_out_a_file_that_names_a_correspondent_near_private_mail_wording(self):
        files = {  # text, and whether it is mirrored
            "LANE-P/near.md": ("Quorvin wrote back.\nHe answered privately on Monday.\n", False),
            "LANE-P/two-lines.md": ("Mirabel Testwood\nasked again\nin a private reply\n", False),
            "LANE-P/three-lines.md": ("Mirabel Testwood\nasked again\nlater on\nin a private reply\n", True),
            "LANE-P/public.md": ("Quorvin commented on the public pull request.\n", True),
            "LANE-P/no-name.md": ("Someone replied by mail.\n", True),
            "LANE-P/longer-names.md": ("Quorvinson and McQuorvin replied by mail.\n", True),
            "LANE-P/quorvin.md": ("QUORVIN sent a PRIVATE MESSAGE\n", False),
            "LANE-P/before.md": ("in a private reply\nasked again\nMirabel Testwood\n", False),
            "LANE-P/wrapped-name.md": ("Mirabel\nTestwood\nasked again\nin a private reply\n", False),
            "LANE-P/wrapped-phrase.md": ("in a private\nreply\nasked again\nQuorvin\n", False),
            "LANE-P/underscore.md": ("see quorvin_thread, answered privately\n", False),
            "LANE-P/phrase-1.md": ("Quorvin sent it as private mail.\n", False),
            "LANE-P/phrase-2.md": ("Quorvin replied by mail.\n", False),
            "LANE-P/phrase-3.md": ("Quorvin told us in private.\n", False),
            "LANE-P/phrase-4.md": ("Quorvin answered off-list.\n", False),
            "LANE-P/phrase-5.md": ("Quorvin replied via email.\n", False),
        }
        for rel, (text, _) in files.items():
            write(self.root, rel, text)
        p = mirror(self.root, self.dest, self.published)
        kept = {rel for rel, (_, mirrors) in files.items() if mirrors}
        self.assertEqual({rel for rel in files if rel in mirrored(self.dest)}, kept)
        skips = json.loads(p.stdout.splitlines()[-1])["skipped"]
        self.assertEqual((len(skips), {why for _, why in skips}), (len(files) - len(kept), {"private mail"}))
        self.assertNotRegex(p.stdout + p.stderr, NAMED)  # the skip lines name nobody

    def test_every_skipped_path_hides_a_correspondents_name(self):
        for name in ("quorvin_notes", "reply_quorvin", "quorvin2", "mirabel_testwood", "mirabel-testwood", "Mirabel Testwood"):
            write(self.root, f"LANE-R/{name}.md", "Quorvin answered privately.\n")
        write(self.root, "LANE-R/quorvin-state.md", "key " + "AK" + "IA" + "Q" * 16 + "\n")  # a credential pattern
        p = mirror(self.root, self.dest, self.published)
        self.assertEqual(sorted(json.loads(p.stdout.splitlines()[-1])["skipped"]), sorted(
            [["LANE-R/<name>_notes.md", "private mail"], ["LANE-R/reply_<name>.md", "private mail"],
             ["LANE-R/<name>2.md", "private mail"], ["LANE-R/<name>-state.md", "aws-access-key"]]
            + [["LANE-R/<name>.md", "private mail"]] * 3))
        self.assertNotRegex(p.stdout + p.stderr, NAMED)


class MainTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root, self.published, self.dest = (os.path.join(tmp.name, d) for d in ("runs", "work", "staging"))
        # ops_sync.py's staging folder isn't in the lab folder this run; the receiver's work/ holds two older copies.
        write(self.root, "LANE-A/NOTES.md", "genuine work\n")
        write(self.published, "LANE-A/NOTES.md", "genuine work\n")
        write(self.published, "ops-stage/skills/old.md", "published by an older run\n")
        write(self.published, "LANE-B/copy/ops/FILES.md", MANIFEST)
        write(self.published, "LANE-B/copy/skills/y.md", "a copied skill\n")
        self.names_file = correspondents(tmp.name)
        self.calls, self.out = [], io.StringIO()

    def remote(self, cmd, inp=None, timeout=300):
        """The lab host: the mirror runs for real on the folders here, and each tracker step only records its command."""
        self.calls.append(cmd)
        if not cmd.startswith("nice -n 10 python3 -c "):
            return subprocess.CompletedProcess(cmd, 0, "", "")
        args = json.loads(inp)
        self.assertEqual((args["dest"], args["published"]), (work_sync.STAGE, work_sync.TRK + "/work"))
        args.update(dest=self.dest, published=self.published)
        return run_mirror(self.root, args, shlex.split(cmd)[-1])

    def run_main(self, remote, own):
        with tempfile.TemporaryDirectory() as tmp, mock.patch.object(ops_sync, "own_pattern", **own), \
                mock.patch.object(ops_sync, "PRIVATE_NAMES_FILE", self.names_file), \
                mock.patch.object(work_sync, "aws", side_effect=remote), \
                mock.patch.object(work_sync, "LOCK", os.path.join(tmp, "lock")), \
                mock.patch.object(work_sync.gate_push, "secret_tokens", return_value=[]), \
                mock.patch.object(sys, "argv", ["work_sync.py"]), contextlib.redirect_stdout(self.out):
            return work_sync.main()

    def test_no_lab_step_runs_without_our_address_list(self):
        calls = []
        with self.assertRaises(SystemExit):
            self.run_main(lambda *a, **k: calls.append(a), {"side_effect": SystemExit("list missing")})
        self.assertEqual(calls, [])

    def test_no_lab_step_runs_without_the_correspondents_list(self):
        for label, text in (("missing", None), ("empty", ""), ("comments only", "# no one\n"), ("no letters", "-- .\n")):
            with self.subTest(list=label):
                calls, self.names_file = [], os.path.join(self.root, label.replace(" ", "-"))
                if text is not None:
                    write(self.root, os.path.basename(self.names_file), text)
                with self.assertRaises(SystemExit):
                    self.run_main(lambda *a, **k: calls.append(a), {"return_value": re.compile("(?!)")})
                self.assertEqual(calls, [])

    def test_failure_lines_hide_a_correspondents_name(self):
        said = "cannot read /srv/x/Mirabel_Testwood/quorvin2.md"
        for failing, line in (("nice -n 10 python3 -c ", "WORK-SYNC-FAIL mirror: "),
                              ("rsync ", "WORK-SYNC-FAIL rsync (work/ restored): ")):
            def remote(cmd, inp=None, timeout=300, failing=failing):
                return subprocess.CompletedProcess(cmd, 1, "", said) if cmd.startswith(failing) else self.remote(cmd, inp)
            with self.subTest(step=line.split()[1]):
                self.out = io.StringIO()
                self.assertEqual(self.run_main(remote, {"return_value": re.compile("(?!)")}), 1)
                self.assertIn(line + "cannot read /srv/x/<name>/<name>2.md", self.out.getvalue().splitlines())
                self.assertNotRegex(self.out.getvalue(), NAMED)

    def test_published_export_copies_are_kept_as_they_are(self):
        self.assertEqual(self.run_main(self.remote, {"return_value": re.compile("(?!)")}), 0)
        rsync = next(c for c in self.calls if c.startswith("rsync "))
        # rsync --delete neither sends nor deletes what an exclude rule matches; this checks the rules, not rsync.
        self.assertEqual(set(re.findall(r"'--filter=- (\S+)'", rsync)), {"ops-stage/", "/ops-stage/", "/LANE-B/copy/"})

    def test_an_unreadable_marker_stops_the_run_before_the_tracker(self):
        for tree in (self.root, self.published):
            marker = os.path.join(tree, "LANE-C", "ops", "FILES.md")
            write(tree, os.path.relpath(marker, tree), MANIFEST)
            os.chmod(marker, 0)
            self.addCleanup(os.chmod, marker, 0o600)
            with self.subTest(tree=os.path.basename(tree)):
                self.calls.clear()
                self.assertEqual(self.run_main(self.remote, {"return_value": re.compile("(?!)")}), 1)
                self.assertEqual(len(self.calls), 1)  # the mirror only: no step touched the tracker
            os.chmod(marker, 0o600)


if __name__ == "__main__":
    unittest.main()
