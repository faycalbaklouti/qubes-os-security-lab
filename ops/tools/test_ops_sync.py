"""Tests for the scrub, the export filters and the remote reads of ops_sync.py. Every address, name and entry here is
made up and joined at run time, so that this file scans and scrubs clean when it is published."""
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
OWN, OWN_LISTED, OWN_HOST = (DOT.join(("10", "99", "254", last)) for last in ("254", "253", "252"))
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
                     HOST + REGION + ":22"):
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

    def test_escaped_public_addresses_go_by_kind_outside_skills(self):
        qube = esc(DOT.join(("10", "137", "0", "5")))
        text = "\\b" + esc(GLOBAL) + "\\b and " + qube
        self.assertEqual(ops_sync.scrub(text, "ops/tools/x.py"), "\\b<public-ip>\\b and " + qube)
        self.assertEqual(ops_sync.scrub(text, "skills/x/SKILL.md"), text)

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
        luks = next(rx for rx, _ in ops_sync.SCRUB_RE if rx.search(f"LUKS passphrase {TICK}x{TICK}"))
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
        # The lab host prints the list's mode and size, its name as hostname gives it (bare or qualified), then the list.
        name = "ip-" + OWN_HOST.replace(DOT, "-")
        body = f"# retired hosts\n{OWN_LISTED}\n{DOCKER}\n{LIBVIRT}\n".encode()

        def lab(listed=body, mode=b"600", size=None, host=name.encode()):
            return b"%s %d\n%s\n" % (mode, len(listed) if size is None else size, host) + listed
        with mock.patch.object(ops_sync, "_LAB_ADDRS", {OWN}):
            for host in (name, name + ".ec2.internal", name + REGION):
                with self.subTest(host=host), mock.patch.object(ops_sync.subprocess, "run", answer(0, lab(host=host.encode()))):
                    rx = ops_sync.own_pattern()
                    for value in (OWN, OWN_LISTED, OWN_HOST):
                        self.assertTrue(rx.search(f"at {value} now"), value)
                    for value in (DOCKER, LIBVIRT):
                        self.assertIsNone(rx.search(f"at {value} now"), value)
            bad = {"missing": answer(1, b""),
                   "short read": answer(0, lab(size=len(body) + 5)),
                   "readable by others": answer(0, lab(mode=b"644")),
                   "no host name": answer(0, lab(host=b"")),
                   "addresses for a host name": answer(0, lab(host=" ".join((OWN_HOST, DOCKER, LIBVIRT)).encode())),
                   "a host name with more text": answer(0, lab(host=(name + " extra").encode())),
                   "a host name outside AWS": answer(0, lab(host=(name + DOT.join(("", "example", "org"))).encode())),
                   "octets over 255": answer(0, lab(host=("ip-" + "-".join(("999",) * 4)).encode())),
                   "an octet with a leading zero": answer(0, lab(host=("ip-" + "-".join(("172", "31", "01", "02"))).encode())),
                   "not an address": answer(0, lab(b"not-an-address")),
                   "empty list": answer(0, lab(b""))}
            for why, run in bad.items():
                with self.subTest(why=why), mock.patch.object(ops_sync.subprocess, "run", run):
                    with self.assertRaises(SystemExit) as stop:
                        ops_sync.own_pattern()
                    for value in (OWN, OWN_LISTED, OWN_HOST, name, "not-an-address"):
                        self.assertNotIn(value, str(stop.exception))
        with mock.patch.object(ops_sync, "_LAB_ADDRS", set()), mock.patch.object(ops_sync.subprocess, "run", answer(0, lab())), \
                self.assertRaises(SystemExit):
            ops_sync.own_pattern()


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


if __name__ == "__main__":
    unittest.main()
