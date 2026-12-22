"""Tests for public_scan.py. Each test scans a small git repository built here, or files that a stand-in for git
serves. Every made-up value is joined at run time, so that this file itself scans and scrubs clean when ops_sync.py
publishes it."""
import base64
import contextlib
import io
import os
import re
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

import public_scan

GIT_ENV = dict(os.environ, GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_NOSYSTEM="1")
DOT, COLON, AT = ".", ":", "@"
GLOBAL_V4 = DOT.join(("9", "9", "9", "8"))
V6_PREFIX = COLON.join(("2001", "4860", "4860"))
KEY_HEAD, KEY_FOOT = "-----BEGIN " + "OPENSSH PRIVATE" + " KEY-----", "-----END " + "OPENSSH PRIVATE" + " KEY-----"
KEY_LINES = [base64.b64encode(b"made-up bytes for a test, not a key at all").decode()] * 2
HOST = "ip-" + "-".join(("10", "99", "255", "255"))
REGION = DOT.join(("", "eu-central-1", "compute", "internal"))

FOUND = {
    "email": [AT.join(("ops", "relay-fixture" + tld)) for tld in (".sh", ".py", ".zip", ".target")]
             + [AT.join(("ops", "not" + "example.com"))],
    "private-key": ['{"key": "' + "\\n".join([KEY_HEAD] + KEY_LINES + [KEY_FOOT]) + '"}',
                    "\n".join("-" + x for x in [KEY_HEAD] + KEY_LINES + [KEY_FOOT]),
                    "\n".join("+" + x for x in [KEY_HEAD] + KEY_LINES + [KEY_FOOT])],
    "public-ipv4": [f"ask {GLOBAL_V4}.", "\\b" + GLOBAL_V4.replace(DOT, "\\.") + "\\b"],
    "public-ipv6": [f"at {V6_PREFIX}::{COLON.join(('88', '88'))} now", f"at {V6_PREFIX}:: now", f"at {V6_PREFIX}::1111.",
                    "\\b" + V6_PREFIX + "::1111\\b", "\\n" + V6_PREFIX + "::1111\\n",
                    f"at {COLON.join((V6_PREFIX, '1', '2', '3', '4', '5'))}: ok", f"at {V6_PREFIX}::: ok"],
    "aws-internal-hostname": [f"ubuntu{AT}{HOST}:~$", HOST.upper() + ".EC2.INTERNAL", f"lab_{HOST}_old",
                              HOST + REGION, "\\b" + HOST + "\\b", "\\s" + HOST, "\\W" + HOST.upper(),
                              HOST.replace("-", "\\-")],
}
BENIGN = {
    "rpm-version": "python3-xen-" + DOT.join(("4", "19", "6", "6")) + ".fc41 kernel-" + DOT.join(("4", "14", "2", "1")) + "-1",
    "mac-address": COLON.join(("aa", "bb", "cc", "dd", "ee", "ff")) + " " + COLON.join(("20", "1a", "2b", "3c", "4d", "5e")),
    "clock-time": COLON.join(("23", "59", "59")) + " " + COLON.join(("12", "34", "56")) + ".789",
    "unit-name": AT.join(("serial-getty", "hvc0.service")) + " " + AT.join(("qubes-vm", "sys-net.service")),
    "key-header-only": KEY_HEAD + "\nthe first bytes of a trace end here",
    "public-subdomain": AT.join(("devel", "lists.example.org")),
    "code-slice": "x[1::2]",
    "longer-word": "zip-" + "-".join(("1", "2", "3", "4")) + " vip-" + "-".join(("10", "0", "0", "1", "x")),
    "nine-groups": COLON.join((V6_PREFIX, "1", "2", "3", "4", "5", "6")),
    "multicast": "mdns " + DOT.join(("224", "0", "0", "251")) + " ssdp " + DOT.join(("239", "255", "255", "250")),
}


def commit(repo, files):
    for name, text in files.items():
        path = os.path.join(repo, name)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8") as fh:
            fh.write(text + "\n")
    for args in (["init", "-q"], ["add", "-A"],
                 ["-c", "user.name=t", "-c", "user.email=t" + AT + "example.com", "commit", "-qm", "t"]):
        subprocess.run(["git", "-C", repo] + args, check=True, capture_output=True, env=GIT_ENV)


def by_file(stdout):
    """The kinds of hit the scan printed, by file."""
    hits = {}
    for line in stdout.splitlines():
        kind, _, where = line.partition("\t")
        hits.setdefault(where.rsplit(":", 1)[0], set()).add(kind)
    return hits


def scan_repo(repo, *args, stdin=None):
    """Scans a repository with these arguments and this text on stdin; returns what scan() returns."""
    p = subprocess.run([sys.executable, public_scan.__file__, "--repo", repo, *args], input=stdin,
                       capture_output=True, text=True, env=GIT_ENV)
    return p.returncode, by_file(p.stdout), p.stdout + p.stderr


def scan(files, path="ops/", ref="HEAD"):
    """Scans the files as committed; returns the exit status, the hit kinds by file and the whole output."""
    with tempfile.TemporaryDirectory() as repo:
        commit(repo, files)
        return scan_repo(repo, "--ref", ref, "--path", path)


def scan_served(files, path, out=None, err=None):
    """Scans the files in this process, served by a stand-in for git so that no repository or commit is made;
    returns what scan() returns."""
    blobs = {format(n, "040x"): (name, (text + "\n").encode()) for n, (name, text) in enumerate(files.items())}
    listing = b"".join(b"100644 blob %s %d\t%s\0" % (oid.encode(), len(data), name.encode())
                       for oid, (name, data) in blobs.items())

    def git(args, **kwargs):
        return subprocess.CompletedProcess(args, 0, listing if "ls-tree" in args else blobs[args[-1]][1], b"")
    out, err, status = out or io.StringIO(), err or io.StringIO(), None
    argv = ["public_scan.py", "--repo", "unused", "--ref", "HEAD", "--path", path]
    with mock.patch.object(public_scan.subprocess, "run", git), mock.patch.object(sys, "argv", argv), \
            contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
        try:
            public_scan.main()
        except SystemExit as stop:
            status = stop.code
    return status, by_file(out.getvalue()), out.getvalue() + err.getvalue()


class ScanTest(unittest.TestCase):
    def test_finds_each_kind_without_printing_the_value(self):
        files = {f"ops/{kind}-{i}.txt": text for kind, texts in FOUND.items() for i, text in enumerate(texts)}
        files.update({f"ops/benign-{name}.txt": text for name, text in BENIGN.items()})
        status, hits, out = scan(files)
        self.assertEqual(status, 1)
        for kind, texts in FOUND.items():
            for i in range(len(texts)):
                with self.subTest(kind=kind, case=i):
                    self.assertIn(kind, hits.get(f"ops/{kind}-{i}.txt", set()))
        for name in BENIGN:
            with self.subTest(benign=name):
                self.assertNotIn(f"ops/benign-{name}.txt", hits)
        for value in (GLOBAL_V4, V6_PREFIX, HOST, KEY_LINES[0], "relay-fixture"):
            self.assertNotIn(value, out)

    def test_reviewed_skill_values_pass_but_unreviewed_ones_like_them_are_hits(self):
        # Each value the scan accepts, reviewed for skills/qubes-description-quality/tools/ or a public DNS resolver in
        # its usual IPv6 form, in the shape of its line there, and a made-up value of each kind that nobody reviewed.
        resolver, version, trailer = '"{}",', "Xen {} ran cleanly.", "Co-authored-by: Sisyphus <{}>"
        resolvers = (("1", "1", "1", "1"), ("1", "0", "0", "1"), ("8", "8", "8", "8"), ("8", "8", "4", "4"),
                     ("9", "9", "9", "9"))
        v6_resolvers = (("2606", "4700", "4700", "", "1111"), ("2606", "4700", "4700", "", "1001"),
                        ("2001", "4860", "4860", "", "8888"), ("2001", "4860", "4860", "", "8844"), ("2620", "fe", "", "fe"),
                        ("2620", "fe", "", "9"))
        reviewed = [resolver.format(DOT.join(parts)) for parts in resolvers]
        reviewed += [resolver.format(COLON.join(parts)) for parts in v6_resolvers]
        reviewed += [version.format(DOT.join(("4", "19", "6", "1"))),
                     trailer.format(AT.join(("clio-agent", "sisyphuslabs.ai")))]
        made_up = {"public-ipv4": [resolver.format(DOT.join(("8", "8", "8", "9"))),
                                   version.format(DOT.join(("4", "19", "6", "2")))],
                   "public-ipv6": [resolver.format(COLON.join(("2606", "4700", "4700", "", "1112")))],
                   "email": [trailer.format(AT.join(("jane", "sisyphuslabs.ai")))]}
        files = {f"skills/reviewed-{i}.py": text for i, text in enumerate(reviewed)}
        files.update({f"skills/{kind}-{i}.py": text for kind, texts in made_up.items() for i, text in enumerate(texts)})
        status, hits, out = scan_served(files, "skills/")
        self.assertEqual(status, 1, out)
        self.assertEqual(hits, {f"skills/{kind}-{i}.py": {kind} for kind, texts in made_up.items()
                                for i in range(len(texts))})

    def test_hits_that_cannot_be_written_out_stop_the_scan_before_its_summary(self):
        class Full(io.StringIO):
            def flush(self):
                raise OSError(28, "No space left on device")
        err = io.StringIO()
        with self.assertRaises(OSError):
            scan_served({"skills/a.py": f"ask {GLOBAL_V4}."}, "skills/", Full(), err)
        self.assertNotIn("scanned", err.getvalue())  # run as a script, the error goes through fail(): exit 2

    def test_a_clean_tree_passes(self):
        status, hits, out = scan({f"ops/{name}.txt": text for name, text in BENIGN.items()})
        self.assertEqual((status, hits), (0, {}))
        self.assertIn(f"scanned {len(BENIGN)} text files", out)

    def test_a_scan_that_cannot_finish_fails(self):
        for path, ref in (("nothing/", "HEAD"), ("ops/", "no-such-ref")):
            with self.subTest(path=path, ref=ref):
                status, hits, out = scan({"ops/a.txt": "text"}, path=path, ref=ref)
                self.assertEqual((status, hits), (2, {}))
                self.assertIn("did not finish", out)

    def test_a_scan_against_a_base_reads_only_the_files_that_the_ref_adds_or_changes(self):
        with tempfile.TemporaryDirectory() as repo:
            commit(repo, {"ops/kept.txt": f"ask {GLOBAL_V4}.", "ops/edited.txt": "text", "ops/gone.txt": "text"})
            os.remove(os.path.join(repo, "ops", "gone.txt"))
            commit(repo, {"ops/edited.txt": f"ask {GLOBAL_V4}.", "ops/added.txt": "text"})
            os.rename(os.path.join(repo, "ops", "kept.txt"), os.path.join(repo, "ops", "moved.txt"))
            commit(repo, {})
            cases = {  # the path, base and ref, then the exit status, the hits by file and a line of the output
                ("ops/", "HEAD~2", "HEAD~1"): (1, {"ops/edited.txt": {"public-ipv4"}}, "scanned 2 text files"),
                ("ops/", "HEAD~1", "HEAD"): (1, {"ops/moved.txt": {"public-ipv4"}}, "scanned 1 text files"),  # a rename
                ("ops/", "HEAD", "HEAD"): (0, {}, "scanned 0 text files"),
                ("ops/", "no-such-ref", "HEAD"): (2, {}, "did not finish"),
                ("nothing/", "HEAD", "HEAD"): (2, {}, "did not finish"),
            }
            for (path, base, ref), (status, hits, said) in cases.items():
                with self.subTest(path=path, base=base, ref=ref):
                    got = scan_repo(repo, "--ref", ref, "--path", path, "--base", base)
                    self.assertEqual(got[:2], (status, hits), got[2])
                    self.assertIn(said, got[2])

    def test_our_own_addresses_read_from_stdin_are_hits_named_only_by_their_kind(self):
        own = DOT.join(("10", "99", "254", "254"))
        with tempfile.TemporaryDirectory() as repo:
            commit(repo, {"ops/notes.txt": f"lab at {own} now", "ops/other.txt": "text"})
            cases = {re.escape(own): (1, {"ops/notes.txt": {"own-address"}}), re.escape(own) + "\n": (1, {"ops/notes.txt": {"own-address"}}),
                     "": (2, {}), " \n\t": (2, {})}
            for stdin, (status, hits) in cases.items():
                with self.subTest(stdin=repr(stdin)):
                    got = scan_repo(repo, "--ref", "HEAD", "--path", "ops/", "--own-pattern-stdin", stdin=stdin)
                    self.assertEqual(got[:2], (status, hits), got[2])
                    self.assertNotIn(own, got[2])

    def test_a_file_too_large_to_read_counts_as_a_hit(self):
        out = io.StringIO()
        with tempfile.TemporaryDirectory() as repo:
            commit(repo, {"ops/big.txt": "x" * 64, "ops/small.txt": "text"})
            argv = ["public_scan.py", "--repo", repo, "--ref", "HEAD", "--path", "ops/"]
            with mock.patch.object(public_scan, "MAX_BLOB", 10), mock.patch.object(sys, "argv", argv), \
                    mock.patch.dict(os.environ, GIT_ENV), contextlib.redirect_stdout(out), \
                    contextlib.redirect_stderr(io.StringIO()), self.assertRaises(SystemExit) as stop:
                public_scan.main()
        self.assertEqual(stop.exception.code, 1)
        self.assertEqual(out.getvalue(), "unscanned-large\tops/big.txt\n")


if __name__ == "__main__":
    unittest.main()
