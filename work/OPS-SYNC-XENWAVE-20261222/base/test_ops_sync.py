"""Tests for the scrub, the export filters and the remote reads of ops_sync.py. Every address, name and entry here is
made up and joined at run time, so that this file scans and scrubs clean when it is published."""
import contextlib
import io
import os
import re
import shlex
import subprocess
import sys
import tarfile
import tempfile
import unittest
from unittest import mock

sys.path.insert(0, "/tmp/opencode/completion-20261212")
import ops_sync  # noqa: E402
import public_scan  # noqa: E402

DOT, AT, TICK = ".", "@", "`"
OWN, OWN_LISTED, OWN_HOST, OWN_ASSIGNED = (DOT.join(("10", "99", "254", last)) for last in ("254", "253", "252", "251"))
OWN_V6 = ":".join(("2001", "db8", "", "5"))
GLOBAL = DOT.join(("9", "9", "9", "9"))
HOST = "ip-" + "-".join(("10", "99", "255", "255"))
REGION = DOT.join(("", "eu-central-1", "compute", "internal"))
DOCKER, LIBVIRT = DOT.join(("172", "17", "0", "1")), DOT.join(("192", "168", "122", "1"))


def esc(addr):
    return addr.replace(DOT, "\\" + DOT)


def answer(code, out):
    return lambda *args, **kwargs: subprocess.CompletedProcess(args, code, out, b"")


RUN = subprocess.run  # the real one, for a stand-in that runs a command here


class ScrubTest(unittest.TestCase):
    def setUp(self):
        patcher = mock.patch.object(ops_sync, "_LAB_IPS", ops_sync._exact_rx({OWN}))
        patcher.start()
        self.addCleanup(patcher.stop)

    def test_cloud_host_names_go_whole_and_the_scan_agrees(self):
        detect = re.compile(public_scan.IDENTIFIERS["aws-internal-hostname"])
        for text in (f"ubuntu{AT}{HOST}:~$", HOST.upper() + ".EC2.INTERNAL", f"lab_{HOST}_old",
                     HOST + REGION + ":22", "\\b" + HOST + "\\b", HOST.replace("-", "\\-")):
            for path in ("ops/notes.md", "skills/x/SKILL.md"):
                with self.subTest(text=text, path=path):
                    out = ops_sync.scrub(text, path)
                    self.assertTrue(detect.search(text))
                    self.assertIsNone(detect.search(out))
                    self.assertIn("<cloud-host>", out)
                    self.assertNotRegex(out, r"(?i)internal")

    def test_our_addresses_go_in_plain_and_escaped_forms_only(self):
        for path in ("ops/notes.md", "skills/x/SKILL.md"):
            for text in (f"host {OWN} up", f"host {OWN}.", "\\b" + esc(OWN) + "\\b", "\\n" + OWN + "\\n", f"[{OWN}]:22",
                         f"{OWN}:22", f"http://{OWN}:8080/x", f"scp f {OWN}:/srv/x", f"ssh -L 8080:{OWN}:80",
                         f"host:{OWN}"):
                with self.subTest(text=text, path=path):
                    out = ops_sync.scrub(text, path)
                    self.assertIn("<host-ip>", out)
                    self.assertNotIn(OWN, out.replace("\\", ""))
        for text in (OWN + "5", OWN + ".5", "1" + OWN):
            with self.subTest(longer=text):
                self.assertEqual(ops_sync.scrub(text, "skills/x/SKILL.md"), text)
        v6 = ":".join(("2001", "db8", "", "1"))
        rx = ops_sync._exact_rx({OWN, v6})
        for text in (f"at {v6} now", f"[{v6}]:22", f"{OWN}:22"):
            with self.subTest(found=text):
                self.assertTrue(rx.search(text))
        for text in (v6 + ":5", "5:" + v6):  # a longer IPv6 address isn't ours
            with self.subTest(longer=text):
                self.assertIsNone(rx.search(text))

    def test_multicast_group_addresses_stay_in_every_file(self):
        text = "mdns " + DOT.join(("224", "0", "0", "251")) + ", ssdp " + DOT.join(("239", "255", "255", "250"))
        for path in ("ops/notes.md", "skills/x/SKILL.md"):
            with self.subTest(path=path):
                self.assertEqual(ops_sync.scrub(text, path), text)

    def test_escaped_public_addresses_go_by_kind_outside_skills(self):
        qube, v6 = esc(DOT.join(("10", "137", "0", "5"))), ":".join(("2a00", "1", "2", "3", "", "4"))
        text = "\\b" + esc(GLOBAL) + "\\b and " + qube + " and \\b" + v6 + "\\b"
        self.assertEqual(ops_sync.scrub(text, "ops/tools/x.py"), "\\b<public-ip>\\b and " + qube + " and \\b<public-ip>\\b")
        self.assertEqual(ops_sync.scrub(text, "skills/x/SKILL.md"), text)

    def test_an_address_before_a_colon_goes_with_the_colon_kept_and_the_scan_agrees(self):
        # After \b or \n only the exact pass sees an IPv6 address: SCRUB_ADDR's rule wants no letter before one.
        v6, prefix = ":".join(("2a00", "1", "2", "3", "", "4")), ":".join(("2a00", "1", "2", "3", "", ""))
        lines = {"\\b" + v6 + ": ok": "\\b<public-ip>: ok", "\\n" + v6 + ": ok": "\\n<public-ip>: ok",
                 "\\b" + prefix + ": ok": "\\b<public-ip>: ok"}
        lines.update({text: text for text in ("\\b" + ":".join(("2001", "db8", "", "1")) + ": ok",  # not global
                                              "fe80::1: ok", "ff02::1: ok")})  # link-local, multicast
        for text, expected in lines.items():
            with self.subTest(text=text):
                self.assertEqual(ops_sync.scrub(text, "ops/notes.md"), expected)
        with tempfile.TemporaryDirectory() as repo, mock.patch.dict(os.environ, GIT_ENV):
            os.mkdir(os.path.join(repo, "ops"))
            with open(os.path.join(repo, "ops", "notes.md"), "w", encoding="utf-8") as fh:
                fh.write("".join(ops_sync.scrub(text, "ops/notes.md") + "\n" for text in lines))
            for args in (("init", "-q"), ("add", "-A"), ("commit", "-qm", "t")):
                git("-C", repo, *args)
            p = RUN([sys.executable, public_scan.__file__, "--repo", repo, "--ref", "HEAD", "--path", "ops/"],
                    capture_output=True, text=True, stdin=subprocess.DEVNULL)
        self.assertEqual((p.returncode, p.stdout), (0, ""), p.stderr)

    def test_email_allow_list_needs_a_label_boundary(self):
        self.assertEqual(ops_sync.scrub("write to " + AT.join(("a", "not" + "example.com")), "ops/x.md"), "write to <email>")
        kept = "write to " + AT.join(("devel", "lists.example.org"))
        self.assertEqual(ops_sync.scrub(kept, "ops/x.md"), kept)

    def test_a_luks_passphrase_between_backticks_goes_from_every_file(self):
        text = f"unlock it with the LUKS passphrase {TICK}made up 1{TICK} at boot"
        for path in ("ops/notes.md", "skills/x/SKILL.md"):
            with self.subTest(path=path):
                self.assertEqual(ops_sync.scrub(text, path),
                                 "unlock it with the LUKS passphrase (see the boot script on the lab host) at boot")

    def test_the_luks_rule_keeps_its_line_when_ops_sync_publishes_itself(self):
        # main() scrubs this module's own source like any other file and publishes it as ops/tools/ops_sync.py.
        luks = <redacted> for rx, _ in ops_sync.SCRUB_RE if rx.search(f"LUKS passphrase {TICK}x{TICK}"))
        with open(ops_sync.__file__, encoding="utf-8") as fh:
            source = fh.read()
        lines = source.splitlines()
        n = next(i for i, line in enumerate(lines) if luks.pattern in line)
        self.assertEqual(ops_sync.scrub(source, "ops/tools/ops_sync.py").splitlines()[n], lines[n])

    def test_hosting_account_order_cost_and_payment_details_go_by_kind(self):
        # The values come in through format(), so that no line of this file matches a rule when it is published.
        handle, order = "-".join(("ab123456", "ovh")), "123456789"
        cases = [  # template, made-up values, what scrub() makes of them
            ("account {} (ovh2), order {}, {} EUR incl. tax ({} + {} VAT), paid with {} on file; for host perf2bm.",
             (handle, order, "120.00", "100.00", "20.00", "card"),
             "account <account> (ovh2), order <order-id>, <cost> incl. tax (<cost>), paid with <payment-method>; for host perf2bm."),
            ("{} works; ovh2 order\n  {} still checking", (handle.upper(), order),
             "<account> works; ovh2 order\n  <order-id> still checking"),
            ('Invoice no. {} and order #{}; {{"orderId": {}}}', ("FR12345678", order, order),
             'Invoice no. <order-id> and order #<order-id>; {"orderId": <order-id>}'),
            ("${} + ${} VAT, ${} so far; renews at {} + {} VAT, {} incl. VAT", ("40", "8", "12.50", "99.99", "19.99", "49.99"),
             "<cost>, <cost> so far; renews at <cost>, <cost>"),
            ("about USD {}/h each (USD {} instance + ~{} EBS)", ("0.30", "0.29117", "0.011"),
             "about <cost>/h each (<cost> instance + ~<cost> EBS)"),
            ("paid by {} ending {}, charged to the {} on file, paid via {}", ("credit card", "4242", "card", "PayPal"),
             "paid by <payment-method>, charged to <payment-method>, paid via <payment-method>"),
            ("{}, {}, {}, {} and {}", tuple("-".join(p) for p in (("ab12345", "ovhus"), ("ab12345", "ovhca"), ("ab1234", "ks"),
                                                                ("ab1234", "sys"), ("AB1234", "RIPE"))),
             "<account>, <account>, <account>, <account> and <account>"),
            ("Invoice {} and Order #{}; **order**: `{}`; order\n      {} still open", ("FR-12345678", "INV-12345678", order, order),
             "Invoice <order-id> and Order #<order-id>; **order**: `<order-id>`; order\n      <order-id> still open"),
            ("{} EUR + {} VAT, EUR {} + {}. {} € + {} VAT, €{} + {} VAT", ("100,00", "20,00", "100.00", "20.00") * 2,
             "<cost>, <cost> + <cost>. <cost>, <cost>"),
            ("{} + {} EUR VAT, {} + {} € VAT, {} + ${} VAT, {} + ${} VAT, {} + {}% VAT",
             ("100.00", "20.00", "100,00", "20,00", "100.00", "20.00", "40", "8.00", "100.00", "20"),
             "<cost>, <cost>, <cost>, <cost>, <cost> + 20% VAT"),
            ("$ {} and ${}, ${} + ${}", ("12.50", "12,50", "40.00", "8"), "<cost> and <cost>, <cost> + <cost>"),
            ("paid with {} ending {}, charged to {} on file, billed to {} ending in {}, paid by {} direct debit",
             ("Visa", "4242", "Mastercard", "Amex", "1234", "SEPA"),
             "paid with <payment-method>, charged to <payment-method>, billed to <payment-method>, paid by <payment-method>"),
        ]
        for template, values, expected in cases:
            for path in ("ops/notes.md", "skills/x/SKILL.md"):
                with self.subTest(template=template, path=path):
                    self.assertEqual(ops_sync.scrub(template.format(*values), path), expected)

    def test_public_values_beside_such_details_stay(self):
        order, idiom = "123456789", "> my " + "$" + "0.02, dont forget to clone the vm"
        deployed = "perf2bm (order {}) deployed and up: Qubes 4.3.2, Xen 4.19.4-2, dom0 kernel 6.18.66-2, KSM off"
        run = "2026-12-14 09:30:15 UTC, commit 3f9e2a1c: 41 passed, 2 skipped (95%) on port 8443, order {}"
        bill = "server at {} (20% VAT, VAT 20%), invoiced 2026-12-14"
        cases = {deployed.format(order): deployed.format("<order-id>"), run.format(order): run.format("<order-id>"),
                 bill.format(" + ".join(("100.00", "20.00")) + " VAT"): bill.format("<cost>"),
                 "{} EUR + 20% VAT".format("100.00"): "<cost> + 20% VAT", "${}/month + 10% fee".format("50"): "<cost> + 10% fee"}
        cases.update({text: text for text in ("pam_unix.so # unix (order 10900)", "U53-F1 Tax Statement",
                                              "not paid by the Qubes OS Project; charged to the cgroup; an SD card",
                                              "build 20261214: 41 passed + 2 skipped", "10% + 20% VAT", "U53-F1.2 Tax Statement",
                                              "2026-12-17 tax return", "fc41-ks and vm01-sys", "in order. 20261217 the build ran",
                                              "order; 123456789", "awk '{print $10}'; echo $$12.50 and $1,000",
                                              "awk '{print substr($1,1,12), substr($1,12)}'",
                                              "relay $1234ABCD5678EF901234ABCD5678EF9012345678~Unnamed")})
        for text, expected in cases.items():
            with self.subTest(text=text):
                self.assertEqual(ops_sync.scrub(text, "ops/notes.md"), expected)
        # A dollar idiom in a quoted forum post may go either way.
        self.assertIn(ops_sync.scrub(idiom, "ops/notes.md"), {idiom, idiom.replace("$" + "0.02", "<cost>")})


class OwnAddressTest(unittest.TestCase):
    def test_examples_every_setup_shares_are_never_ours(self):
        for value in (DOT.join(("10", "137", "0", "5")), DOCKER, LIBVIRT, DOT.join(("10", "0", "2", "15")),
                      DOT.join(("127", "0", "0", "1")), DOT.join(("169", "254", "1", "1")), "fe80::1", "::1"):
            with self.subTest(value=value):
                self.assertFalse(ops_sync._identifying(value))
        self.assertTrue(ops_sync._identifying(OWN))
        self.assertTrue(ops_sync._identifying(GLOBAL))

    def test_our_address_list_is_read_whole_or_the_run_stops(self):
        # The lab host prints the list's mode and size, its name as hostname gives it (bare or qualified), its addresses
        # as hostname -I gives them, then the list.
        name = "ip-" + OWN_HOST.replace(DOT, "-")
        body = f"# retired hosts\n{OWN_LISTED}\n{DOCKER}\n{LIBVIRT}\n".encode()
        mine = " ".join((OWN_ASSIGNED, DOCKER, OWN_V6, "")).encode()

        def lab(listed=body, mode=b"600", size=None, host=name.encode(), assigned=b""):
            return b"%s %d\n%s\n%s\n" % (mode, len(listed) if size is None else size, host, assigned) + listed
        with mock.patch.object(ops_sync, "_LAB_ADDRS", {OWN}):
            good = {f"EC2 {host} {'with' if assigned else 'without'} addresses": (lab(host=host.encode(), assigned=assigned), found)
                    for host in (name, name + ".ec2.internal", name + REGION)
                    for assigned, found in ((b"", ()), (mine, (OWN_ASSIGNED, OWN_V6)))}
            good.update({f"outside EC2 {host}": (lab(host=host.encode(), assigned=mine), (OWN_ASSIGNED, OWN_V6))
                         for host in ("xenlab", DOT.join(("xenlab", "example", "net")))})
            for why, (out, found) in good.items():
                with self.subTest(why=why), mock.patch.object(ops_sync.subprocess, "run", answer(0, out)):
                    rx = ops_sync.own_pattern()
                    for value in (OWN, OWN_LISTED, *found, *((OWN_HOST,) if why.startswith("EC2") else ())):
                        self.assertTrue(rx.search(f"at {value} now"), value)
                    for value in (DOCKER, LIBVIRT):
                        self.assertIsNone(rx.search(f"at {value} now"), value)
            bad = {"missing": answer(1, b""),
                   "the answer of the command before hostname -I":
                       answer(0, b"600 %d\n%s\n" % (len(body), name.encode()) + body),
                   "a host outside EC2 without addresses": answer(0, lab(host=b"xenlab")),
                   "a host outside EC2 with loopback addresses only": answer(0, lab(
                       host=b"xenlab", assigned=DOT.join(("127", "0", "0", "1")).encode() + b" ::1")),
                   "a host outside EC2 with a scoped link-local address only": answer(0, lab(
                       host=b"xenlab", assigned=b"fe80::1%eth0")),
                   "a host outside EC2 with shared addresses only": answer(0, lab(
                       host=b"xenlab", assigned=" ".join((DOCKER, LIBVIRT, "fe80::1")).encode())),
                   "a host outside EC2 with an address that isn't one": answer(0, lab(
                       host=b"xenlab", assigned=mine + b"not-an-address")),
                   "an EC2 host with an address that isn't one": answer(0, lab(assigned=b"not-an-address")),
                   "an address for a host name": answer(0, lab(host=OWN_HOST.encode(), assigned=mine)),
                   "a host name with a slash": answer(0, lab(host=b"xen/lab", assigned=mine)),
                   "short read": answer(0, lab(size=len(body) + 5)),
                   "oversized body": answer(0, lab(size=len(body) - 1)),
                   "readable by others": answer(0, lab(mode=b"644")),
                   "no host name": answer(0, lab(host=b"")),
                   "addresses for a host name": answer(0, lab(host=" ".join((OWN_HOST, DOCKER, LIBVIRT)).encode())),
                   "a host name with more text": answer(0, lab(host=(name + " extra").encode())),
                   "a host name with escaped dashes": answer(0, lab(host=name.replace("-", "\\-").encode())),
                   "a host name outside AWS": answer(0, lab(host=(name + DOT.join(("", "example", "org"))).encode())),
                   "octets over 255": answer(0, lab(host=("ip-" + "-".join(("999",) * 4)).encode())),
                   "an octet with a leading zero": answer(0, lab(host=("ip-" + "-".join(("172", "31", "01", "02"))).encode())),
                   "not an address": answer(0, lab(b"not-an-address")),
                   "empty list": answer(0, lab(b""))}
            for why, run in bad.items():
                with self.subTest(why=why), mock.patch.object(ops_sync.subprocess, "run", run):
                    with self.assertRaises(SystemExit) as stop:
                        ops_sync.own_pattern()
                    for value in (OWN, OWN_LISTED, OWN_HOST, OWN_ASSIGNED, OWN_V6, name, "not-an-address"):
                        self.assertNotIn(value, str(stop.exception))
        with mock.patch.object(ops_sync, "_LAB_ADDRS", set()), mock.patch.object(ops_sync.subprocess, "run", answer(0, lab())), \
                self.assertRaises(SystemExit):
            ops_sync.own_pattern()

    def test_an_ec2_name_gives_its_address_however_its_dashes_are_written(self):
        for text in (HOST, "\\b" + HOST + "\\b", HOST.replace("-", "\\-")):
            with self.subTest(text=text):
                self.assertEqual(ops_sync._ec2_addresses(text), {DOT.join(("10", "99", "255", "255"))})


# Names of backups that a folder copied whole leaves out, and names that only look like them.
BACKUP_NAMES = ("c.md.bak", "c.md.bak-20261217T2112Z", "c.md.orig", "c.md~")
LOOKALIKES = ("backup-notes.md", "c.bakery", "c.original", "c.md.bak.md")


class RemoteFilesTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = tmp.name
        for rel in ("srv/a.md", "srv/d/c.md", "srv/shut/s.md", "srv/locked.md"):
            path = os.path.join(self.root, rel)
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, "w", encoding="utf-8") as fh:
                fh.write(rel + "\n")
        os.makedirs(os.path.join(self.root, "srv/empty"))
        for rel in ("srv/shut", "srv/locked.md"):  # a folder that can't be searched and a file that can't be read
            os.chmod(os.path.join(self.root, rel), 0)
            self.addCleanup(os.chmod, os.path.join(self.root, rel), 0o700)

    def read(self, paths, missing):
        """remote_files() with ssh replaced by a local shell that runs the same command in the made-up tree."""
        def ssh(argv, **kwargs):
            cmd = argv[-1]
            self.assertTrue(cmd.startswith("cd / && "), cmd)
            return RUN(["sh", "-c", "cd " + shlex.quote(self.root) + cmd[len("cd /"):]], **kwargs)
        with mock.patch.object(ops_sync.subprocess, "run", ssh):
            return list(ops_sync.remote_files("lab", paths, missing))

    def test_a_missing_path_is_listed_and_the_others_are_read(self):
        missing = []
        got = self.read(["/srv/a.md", "/srv/d", "/srv/b.md", "/srv/gone/x.md"], missing)
        self.assertEqual(got, [("/srv/a.md", "srv/a.md\n"), ("/srv/d/c.md", "srv/d/c.md\n")])
        self.assertEqual(missing, ["lab:/srv/b.md", "lab:/srv/gone/x.md"])
        missing = []
        self.assertEqual(self.read(["/srv/a.md", "/srv/empty"], missing), [("/srv/a.md", "srv/a.md\n")])
        self.assertEqual(missing, ["lab:/srv/empty"])  # a folder without a file brings nothing to publish

    def test_a_read_error_or_an_incomplete_stream_stops_the_run(self):
        for why, paths in {"a folder that can't be searched": ["/srv/a.md", "/srv/shut/s.md"],
                           "a file that can't be read": ["/srv/a.md", "/srv/locked.md"],
                           "nothing there": ["/srv/b.md", "/srv/gone/x.md"],
                           "only a folder without files": ["/srv/empty"]}.items():
            with self.subTest(why=why), self.assertRaises(SystemExit):
                self.read(paths, [])
        def stream(*files):
            buf = io.BytesIO()
            with tarfile.open(fileobj=buf, mode="w") as tf:
                for name, data in files:
                    info = tarfile.TarInfo(name)
                    info.size = len(data)
                    tf.addfile(info, io.BytesIO(data))
            return buf.getvalue()
        whole, paths = stream(("srv/a.md", b"text\n"), ("srv/b.md", b"text\n")), ["/srv/a.md", "/srv/b.md"]
        nul_end = stream(("srv/a.md", bytes(4 * tarfile.BLOCKSIZE)), ("srv/b.md", b"text\n"))
        with mock.patch.object(ops_sync.subprocess, "run", answer(0, whole)):
            self.assertEqual(len(list(ops_sync.remote_files("lab", paths, []))), 2)
        for why, code, out in (("ssh failed", 255, b""), ("tar failed", 2, whole), ("no bytes", 0, b""),
                               ("cut between two files", 0, whole[:2 * tarfile.BLOCKSIZE]), ("no file", 0, stream()),
                               ("cut after a file ending in zero bytes", 0, nul_end[:5 * tarfile.BLOCKSIZE]),
                               ("not a tar stream", 0, b"x" * 2 * tarfile.BLOCKSIZE + bytes(2 * tarfile.BLOCKSIZE))):
            with self.subTest(why=why), mock.patch.object(ops_sync.subprocess, "run", answer(code, out)), \
                    self.assertRaises(SystemExit):
                list(ops_sync.remote_files("lab", paths, []))

    def test_a_folder_copy_leaves_backup_files_out(self):
        for name in BACKUP_NAMES + LOOKALIKES:
            with open(os.path.join(self.root, "srv/d", name), "w", encoding="utf-8") as fh:
                fh.write(name + "\n")
        missing = []
        got = sorted(self.read(["/srv/d"], missing))
        self.assertEqual(got, sorted([("/srv/d/c.md", "srv/d/c.md\n")] + [("/srv/d/" + n, n + "\n") for n in LOOKALIKES]))
        self.assertEqual(missing, [])

    def test_a_folder_copied_on_this_machine_leaves_the_same_names_out(self):
        # The templates, the skills and the resume requests are listed here, not read through tar.
        self.assertEqual([n for n in BACKUP_NAMES + LOOKALIKES if ops_sync._is_backup(n)], list(BACKUP_NAMES))

    def test_a_folder_copied_on_this_machine_leaves_backup_files_and_folders_out(self):
        with tempfile.TemporaryDirectory() as tmp:
            for rel in ("a.md", "a.md.bak", "sub/b.md", "sub/b.md~", "old.bak/c.md", "sub.bak-1/d.md",
                        "sub/deep.orig/e.md", "notes.bakery/f.md", "__pycache__/g.pyc"):
                os.makedirs(os.path.dirname(os.path.join(tmp, rel)), exist_ok=True)
                with open(os.path.join(tmp, rel), "w", encoding="utf-8") as fh:
                    fh.write(rel + "\n")
            got = sorted(os.path.relpath(p, tmp) for p in ops_sync._copied_files(tmp))
        self.assertEqual(got, ["a.md", "notes.bakery/f.md", "sub/b.md"])


# Lines as the lab host prints them for two clones, and the older list that aws-repos.txt holds before a run.
AGENT, CORE = ("|".join((name, f"https://example.org/{name}.git", char * 40)) for name, char in (("agent", "a"), ("core", "c")))
OLD_LIST = "|".join(("gone", "https://example.org/gone.git", "f" * 40)) + "\n"
# git for the made-up clones, without the user's configuration (commit signing, URL rewrites).
GIT_ENV = {"GIT_CONFIG_GLOBAL": os.devnull, "GIT_CONFIG_NOSYSTEM": "1", "GIT_AUTHOR_NAME": "t", "GIT_COMMITTER_NAME": "t",
           "GIT_AUTHOR_EMAIL": AT.join(("t", "x")), "GIT_COMMITTER_EMAIL": AT.join(("t", "x"))}


def git(*args):
    """Run git on a made-up clone and return what it printed."""
    return RUN(["git", *args], capture_output=True, text=True, check=True).stdout.strip()


class RepoListTest(unittest.TestCase):
    """refresh_repo_list() with ssh replaced: by a local shell that runs the same command over made-up clones, or by
    a fixed answer from the lab host."""

    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.dir, self.path = tmp.name, os.path.join(tmp.name, "aws-repos.txt")
        with open(self.path, "w", encoding="utf-8") as fh:
            fh.write(OLD_LIST)
        patcher = mock.patch.object(ops_sync, "REPOS_LIST", self.path)
        patcher.start()
        self.addCleanup(patcher.stop)

    def refresh(self, run):
        """refresh_repo_list() with run in place of subprocess.run; returns what it printed."""
        printed = io.StringIO()
        with mock.patch.object(ops_sync.subprocess, "run", run), contextlib.redirect_stdout(printed):
            ops_sync.refresh_repo_list()
        return printed.getvalue()

    def assert_kept(self, run):
        """With run as ssh, the old list stays as it was, with nothing left beside it, and one line says why; returns
        that line."""
        with open(self.path, "w", encoding="utf-8") as fh:
            fh.write(OLD_LIST)
        printed = self.refresh(run)
        with open(self.path, encoding="utf-8") as fh:
            self.assertEqual(fh.read(), OLD_LIST)
        self.assertEqual(os.listdir(self.dir), ["aws-repos.txt"])
        self.assertEqual(len(printed.splitlines()), 1, printed)
        return printed

    def test_each_clone_gives_its_origin_fetch_url_and_head_sorted_by_name(self):
        # A working clone whose HEAD is behind the branch it fetched, a bare repository and a working clone with its own
        # push URL, made in another order than their names', beside a folder and a file that aren't clones.
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        admin, core, agent = (os.path.join(tmp.name, name) for name in ("core-admin", "core", "agent"))
        urls = {agent: "https://example.org/agent.git", core: "ssh://git" + AT + "example.org/core.git",
                admin: "git://example.org/core-admin.git"}
        with mock.patch.dict(os.environ, GIT_ENV):
            git("init", "-q", "--bare", "-b", "main", core)
            git("init", "-q", "-b", "main", agent)
            git("-C", agent, "commit", "-q", "--allow-empty", "-m", "agent")
            git("-C", agent, "config", "remote.origin.pushurl", "ssh://git" + AT + "example.org/agent.git")
            git("init", "-q", "-b", "main", admin)
            git("-C", admin, "commit", "-q", "--allow-empty", "-m", "audited")
            audited = git("-C", admin, "rev-parse", "HEAD")
            git("-C", admin, "commit", "-q", "--allow-empty", "-m", "fetched")
            fetched = git("-C", admin, "rev-parse", "HEAD")
            git("-C", admin, "update-ref", "refs/remotes/origin/main", fetched)
            git("-C", admin, "reset", "-q", "--soft", audited)
            git("-C", admin, "push", "-q", core, fetched + ":refs/heads/main")
            for path, url in urls.items():
                git("-C", path, "config", "remote.origin.url", url)
            os.mkdir(os.path.join(tmp.name, "notes"))
            with open(os.path.join(tmp.name, "README.md"), "w", encoding="utf-8") as fh:
                fh.write("not a clone\n")
            heads = {admin: audited, core: fetched, agent: git("-C", agent, "rev-parse", "HEAD")}
            with open(self.path, "rb") as old, mock.patch.object(ops_sync, "LAB_REPOS", tmp.name):
                self.refresh(lambda argv, **kwargs: RUN(["sh", "-c", argv[-1]], **kwargs))
                self.assertEqual(old.read(), OLD_LIST.encode())  # replaced whole: a reader of the old list has all of it
        with open(self.path, encoding="utf-8") as fh:
            self.assertEqual(fh.read(), "".join(f"{os.path.basename(p)}|{urls[p]}|{heads[p]}\n" for p in (agent, core, admin)))
        self.assertEqual(os.listdir(self.dir), ["aws-repos.txt"])

    def test_a_read_that_fails_keeps_the_old_list(self):
        def hang(argv, **kwargs):
            raise subprocess.TimeoutExpired(argv, kwargs["timeout"])
        partial = (CORE + "\n" + AGENT + "\n").encode()  # the lines that came through before the read failed
        for why, run in {"ssh failed": answer(255, partial), "the lister failed": answer(1, partial),
                         "no answer in time": hang}.items():
            with self.subTest(why=why):
                self.assert_kept(run)

    def test_an_empty_answer_keeps_the_old_list(self):
        self.assert_kept(answer(0, b""))

    def test_one_malformed_line_keeps_the_whole_old_list(self):
        url, commit = "https://example.org/bad.git", "b" * 40
        for line in (f"bad|{url}", f"bad|{url}|{commit}|more", f"bad||{commit}", f"bad|{url}|", f"bad|{url}|{commit[:12]}",
                     f"bad|{url}|{commit.upper()}", f"..|{url}|{commit}", f"-bad|{url}|{commit}", f"a/b|{url}|{commit}",
                     f"bad|{url} x|{commit}", "", f"bad|{url}|{commit[:39]}", f"bad|{url}|{commit}b",
                     f"caf\u00e9|{url}|{commit}"):
            with self.subTest(line=line):
                self.assert_kept(answer(0, "\n".join((CORE, line, AGENT, "")).encode()))

    def test_an_origin_url_with_credentials_or_another_scheme_keeps_the_old_list_and_is_never_printed(self):
        secret = "madeup-token-1"
        for url in (f"https://u:{secret}{AT}example.org/x.git", f"https://{secret}{AT}example.org/x.git",
                    f"ssh://git:{secret}{AT}example.org/x.git", f"https://example.org/x.git?access_token={secret}",
                    f"https://example.org/x.git#{secret}", f"ftp://example.org/{secret}.git", f"file:///srv/{secret}.git",
                    f"/srv/{secret}.git", f"ext::{secret}", f"https://user:{secret}/x.git",
                    f"https://example.org:{secret}/x.git", "https://example.org:99999/x.git", f"https://[{secret}/x.git",
                    f"https:///{secret}.git", f"ssh://git:{AT}example.org/{secret}.git", f"ssh://{secret}{AT}example.org/x.git",
                    f"ssh://{AT}example.org/{secret}.git"):
            with self.subTest(url=url):
                printed = self.assert_kept(answer(0, "\n".join((CORE, f"x|{url}|" + "b" * 40, AGENT, "")).encode()))
                self.assertNotIn(secret, printed)

    def test_an_answer_cut_short_or_naming_a_clone_twice_keeps_the_old_list(self):
        for why, out in {"no newline at the end": CORE + "\n" + AGENT,
                         "a name listed twice": "\n".join((CORE, AGENT, CORE, "")),
                         "a line break other than a newline": CORE + "\x0c" + AGENT + "\n"}.items():
            with self.subTest(why=why):
                self.assert_kept(answer(0, out.encode()))

    def test_a_clone_that_cannot_be_read_keeps_the_old_list(self):
        def lock(path):
            os.chmod(path, 0)
            self.addCleanup(os.chmod, path, 0o700)

        def unreadable(path):  # git refuses it, as it refuses a clone of another owner (safe.directory)
            git("-C", path, "config", "core.repositoryformatversion", "99")
        for why, spoil, kind in (("a folder that can't be entered", lock, ()),
                                 ("a bare repository git won't read", unreadable, ("--bare",))):
            tmp = tempfile.TemporaryDirectory()
            self.addCleanup(tmp.cleanup)
            agent, core = os.path.join(tmp.name, "agent"), os.path.join(tmp.name, "core")
            with self.subTest(why=why), mock.patch.dict(os.environ, GIT_ENV):
                git("init", "-q", "-b", "main", agent)
                git("-C", agent, "commit", "-q", "--allow-empty", "-m", "agent")
                git("-C", agent, "config", "remote.origin.url", "https://example.org/agent.git")
                git("init", "-q", *kind, "-b", "main", core)
                spoil(core)
                with mock.patch.object(ops_sync, "LAB_REPOS", tmp.name):
                    self.assert_kept(lambda argv, **kwargs: RUN(["sh", "-c", argv[-1]], **kwargs))

    def test_a_missing_list_is_created(self):
        os.unlink(self.path)
        plain = "|".join(("plain", "http://example.org/plain.git", "d" * 40))
        self.refresh(answer(0, (plain + "\n" + AGENT + "\n").encode()))
        with open(self.path, encoding="utf-8") as fh:
            self.assertEqual(fh.read(), AGENT + "\n" + plain + "\n")
        self.assertEqual(os.listdir(self.dir), ["aws-repos.txt"])

    def test_a_failed_write_keeps_the_old_list_and_leaves_no_temporary_file(self):
        with mock.patch.object(ops_sync.os, "replace", side_effect=OSError("no space left")), self.assertRaises(OSError):
            self.refresh(answer(0, (CORE + "\n").encode()))
        with open(self.path, encoding="utf-8") as fh:
            self.assertEqual(fh.read(), OLD_LIST)
        self.assertEqual(os.listdir(self.dir), ["aws-repos.txt"])

    def test_an_unchanged_list_is_not_rewritten(self):
        with open(self.path, "w", encoding="utf-8") as fh:
            fh.write(AGENT + "\n" + CORE + "\n")
        os.utime(self.path, ns=(10 ** 18, 10 ** 18))  # a time that no write now can give it
        before = os.stat(self.path)
        self.refresh(answer(0, (CORE + "\n" + AGENT + "\n").encode()))
        after = os.stat(self.path)
        self.assertEqual((after.st_ino, after.st_mtime_ns), (before.st_ino, before.st_mtime_ns))
        self.assertEqual(os.listdir(self.dir), ["aws-repos.txt"])


class SkillsGateTest(unittest.TestCase):
    def test_only_a_finished_scan_with_address_hits_only_lets_the_push_go_on(self):
        done = "scanned 2 text files under skills/ at T0: {} hits"
        cases = {  # what the scan prints and its exit status -> whether the push may go on
            "clean": ([], done.format(0), 0, True),
            "address hits only": (["public-ipv4\tskills/a.py:1", "email\tskills/b.py:2"], done.format(2), 1, True),
            "another kind of hit": (["github-token\tskills/a.py:1"], done.format(1), 1, False),
            "a crash before the summary": (["public-ipv4\tskills/a.py:1"], None, 1, False),
            "a scan that did not finish": ([], "public_scan: the scan did not finish: x", 2, False),
            "no output at all": ([], None, 0, False),
            "no file scanned": ([], "scanned 0 text files under skills/ at T0: 0 hits", 0, False),
            "hit lines lost": (["public-ipv4\tskills/a.py:1"], done.format(2), 1, False),
            "a summary without its hit count": ([], "scanned 2 text files under skills/ at T0", 0, False),
        }
        with tempfile.TemporaryDirectory() as tmp:
            script, out = os.path.join(tmp, "scan.py"), os.path.join(tmp, "scan-skills.txt")
            for why, (hits, summary, code, passes) in cases.items():
                with open(script, "w", encoding="utf-8") as fh:
                    fh.write(f"import sys\nfor line in {hits!r}:\n    print(line)\n"
                             + (f"print({summary!r}, file=sys.stderr)\n" if summary else "")
                             + f"sys.exit({code})\n")
                gate = ops_sync.skills_gate(f"{shlex.quote(sys.executable)} {shlex.quote(script)}", shlex.quote(out), ":")
                with self.subTest(why=why):
                    p = RUN(["sh", "-c", gate + "exit 0"], capture_output=True, text=True)
                    self.assertEqual(p.returncode, 0 if passes else 4, p.stdout + p.stderr)


class DropPrivateTest(unittest.TestCase):
    def test_access_details_and_mail_to_private_addresses_stay_out(self):
        entries = {
            "access": "- [2026-01-02] The user said their GitHub access is token-only (PAT), so posting needs a tool.\n",
            "private mail": "- [2026-01-02] The report was mailed to " + AT.join(("security", "vendor-fixture.net")) + " at noon.\n",
            "list mail": "- [2026-01-02] The patch was sent to " + AT.join(("devel", "lists.example.org")) + ".\n",
            "decision": "- [2026-01-02] Decided that every issue keeps its title tag.\n",
            "rule": "- [2026-01-02] Keep tokens and passwords out of logs and posts.\n",
        }
        kept, dropped = ops_sync.drop_private("".join(entries.values()), [])
        self.assertEqual(dropped, 2)
        for name in ("list mail", "decision", "rule"):
            self.assertIn(entries[name], kept)

    def test_a_security_teams_private_answers_and_rulings_stay_out_and_our_own_actions_stay(self):
        team, address = "The Example security team", AT.join(("security", "example.org"))
        out = [f"- [2026-01-01] {team} privately asked on 2026-01-01 to stop posting reports in public.\n",
               f"- [2026-01-02] {team} privately ruled that X is intended behaviour, not a vulnerability.\n",
               f"- [2026-01-03] {team} answered by private mail that the fix lands next week.\n",
               "- [2026-01-04] The Example security contact answered by private mail that it is a duplicate.\n",
               f"- [2026-01-05] {address} later decided to treat it as a bug.\n"]
        stay = ["- [2026-01-06] We mailed the Example security team on 2026-01-01.\n",
                "- [2026-01-07] We mailed the Example security team today and asked for a CVE id.\n",
                "- [2026-01-08] Reports go to the security team alone.\n",
                "- [2026-01-09] Our patch got a public list reply: https://lists.example.org/archives/devel/2026-01/msg00007.html\n",
                f"- [2026-01-10] Our report to {address} already said the bug is public.\n",
                "- [2026-01-15] Our note to the security team stated the issue is public.\n"]
        self.assertEqual(ops_sync.drop_private("".join(out + stay), []), ("".join(stay), len(out)))

    def test_an_answer_given_in_private_stays_out_whoever_gave_it(self):
        out = ["- [2026-01-11] A maintainer privately asked us to wait for the release.\n",
               "- [2026-01-12] The maintainer answered by private mail that it is a duplicate.\n",
               "- [2026-01-13] A colleague replied via private e-mails on Monday.\n"]
        stay = ["- [2026-01-14] Security reports go by private mail, never to a public list.\n"]
        self.assertEqual(ops_sync.drop_private("".join(out + stay), []), ("".join(stay), len(out)))


if __name__ == "__main__":
    unittest.main()
