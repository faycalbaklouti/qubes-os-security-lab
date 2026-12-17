"""Small regression tests for the public triage index guard (no network)."""

import contextlib
import importlib.util
import io
import unittest
import hashlib
from unittest import mock

import check_index
from check_index import EXPECTED, OTHERS, ROOT, document_links, linked_issue_numbers, submitted_issue_numbers, touched_files


class TriageIndexTests(unittest.TestCase):
    def run_check(self, others, expected):
        output = io.StringIO()
        with mock.patch.object(check_index, "OTHERS", others), mock.patch.object(check_index, "EXPECTED", expected), \
                contextlib.redirect_stdout(output), contextlib.redirect_stderr(output):
            return check_index.check(), output.getvalue()

    def test_scan_finds_log_only_reference(self):
        self.assertIn(9084, linked_issue_numbers())

    def test_issue_on_submissions_page_needs_no_link(self):
        code, output = self.run_check(OTHERS, EXPECTED | {0})
        self.assertEqual(code, 0, output)

    def test_link_to_unlisted_issue_fails(self):
        code, output = self.run_check(OTHERS - {9084}, EXPECTED - {9084})
        self.assertEqual(code, 1)
        self.assertIn("unexpected=[9084]", output)

    def test_hand_kept_issue_without_link_fails(self):
        code, output = self.run_check(OTHERS | {0}, EXPECTED | {0})
        self.assertEqual(code, 1)
        self.assertIn("missing=[0]", output)

    def test_only_the_item_link_of_a_submissions_row_counts(self):
        spec = importlib.util.spec_from_file_location("refresh_submissions", ROOT / "tools/refresh_submissions.py")
        generator = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(generator)
        issue = {"repo": "QubesOS/qubes-issues", "number": 11422, "url": "https://github.com/QubesOS/qubes-issues/issues/11422",
                 "kind": "issue", "title": "issue", "tag": "", "labels": [], "updated": "2026-12-17T21:11:00Z", "state": "open"}
        pull = dict(issue, repo="QubesOS/qubes-core-admin", number=1044, url="https://github.com/QubesOS/qubes-core-admin/pull/1044",
                    kind="PR", title="https://github.com/QubesOS/qubes-issues/issues/1",
                    labels=["https://github.com/QubesOS/qubes-issues/issues/2"])
        self.assertEqual(submitted_issue_numbers(generator.render([issue, pull])), {11422})

    def test_patch_23_does_not_claim_to_fix_xside(self):
        patch = ROOT / "patches/fourth-pass/23-qubes-gui-daemon-setuid-prop-overflow-and-pacat.patch"
        self.assertEqual(touched_files(patch), {"pulse/pacat-simple-vchan.c"})

    def test_patch_26_only_changes_the_actual_overflow(self):
        patch = ROOT / "patches/fourth-pass/26-qubes-gui-daemon-cardinal-overflow.patch"
        self.assertEqual(touched_files(patch), {"gui-daemon/xside.c"})

    def test_withdrawn_patches_are_non_applicable_with_preserved_archives(self):
        cases = (
            ("third-pass", "03-qubes-core-admin-firewall-restore-devices.patch", "03-UNSAFE-qubes-core-admin-firewall-restore-devices.patch"),
            ("third-pass", "04-qubes-core-admin-client-paranoid-restore-and-qvm-template.patch", "04-UNSAFE-qubes-core-admin-client-paranoid-restore-and-qvm-template.patch"),
            ("third-pass", "05-qubes-core-agent-linux-firewall-and-nftables.patch", "05-UNSAFE-qubes-core-agent-linux-firewall-and-nftables.patch"),
            ("third-pass", "08-qubes-desktop-linux-common-appicons-traversal.patch", "08-INCOMPLETE-qubes-desktop-linux-common-appicons-traversal.patch"),
            ("fourth-pass", "10-xen-419-xenstored-domain-uaf-and-libxenvchan-init.patch", "10-UNSAFE-xen-419-xenstored-domain-uaf-and-libxenvchan-init.patch"),
            ("fourth-pass", "16-linux-xen-netback-mcast-xdp-hash-fixes.patch", "16-UNSAFE-linux-xen-netback-mcast-xdp-hash-fixes.patch"),
            ("fourth-pass", "17-linux-xen-pciback-and-scsiback-fixes.patch", "17-UNSAFE-linux-xen-pciback-and-scsiback-fixes.patch"),
            ("fourth-pass", "22-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.patch", "22-UNSAFE-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.patch"),
            ("fourth-pass", "24-qubes-gui-agent-linux-clipboard-and-window-flags.patch", "24-INCOMPLETE-qubes-gui-agent-linux-clipboard-and-window-flags.patch"),
            ("fourth-pass", "11-qemu-xen-hvm-dirty-bitmap-bounds.patch", "11-INCOMPLETE-qemu-xen-hvm-dirty-bitmap-bounds.patch"),
            ("fourth-pass", "12-qemu-xen-mapcache-vaddr-and-chain-invalidation.patch", "12-UNSAFE-qemu-xen-mapcache-vaddr-and-chain-invalidation.patch"),
            ("fourth-pass", "13-qemu-lsi53c895a-unplug-uaf-and-msgout.patch", "13-UNSAFE-qemu-lsi53c895a-unplug-uaf-and-msgout.patch"),
            ("fourth-pass", "15-qubes-stubdom-double-buffer-fix.patch", "15-UNVERIFIED-qubes-stubdom-double-buffer-fix.patch"),
            ("fourth-pass", "18-linux-usbip-core-iso-and-actual-length.patch", "18-UNVERIFIED-linux-usbip-core-iso-and-actual-length.patch"),
            ("fourth-pass", "19-linux-usbip-vhci-tx-rx-dequeue-uaf.patch", "19-UNSAFE-linux-usbip-vhci-tx-rx-dequeue-uaf.patch"),
            ("fourth-pass", "20-linux-xen-netfront-rx-double-fetch-and-xdp.patch", "20-UNSAFE-linux-xen-netfront-rx-double-fetch-and-xdp.patch"),
            ("fourth-pass", "21-linux-xen-blkfront-free-ring-uaf-double-free.patch", "21-INCOMPLETE-linux-xen-blkfront-free-ring-uaf-double-free.patch"),
            ("fourth-pass", "25-qubes-core-qrexec-daemon-oob-and-null-deref.patch", "25-UNSAFE-qubes-core-qrexec-daemon-oob-and-null-deref.patch"),
        )
        for series, live_name, archive_name in cases:
            with self.subTest(series=series):
                current = ROOT / "patches" / series / live_name
                archived = ROOT / "patches" / series / "withdrawn" / archive_name
                self.assertIn("WITHDRAWN", current.read_text())
                self.assertIn("NOT A PATCH", current.read_text())
                self.assertEqual(touched_files(current), set())
                self.assertTrue(touched_files(archived))

    def test_false_pre_fix_trace_preserved_with_correction(self):
        trace = ROOT / "traces/20-asan-linux-61864-reverse-netfront-blkfront-usbip.txt"
        self.assertEqual(hashlib.sha256(trace.read_bytes()).hexdigest(),
                         "ba540256e919e6e11d54989e89c8f7bf702462f48814bd06f8fd702eecc11e40")
        correction = (ROOT / "verification/maintainer-triage/2026-12-02-qemu-and-frontends-correction.md").read_text()
        self.assertIn("-DFIXED=0", correction)
        self.assertIn("#ifdef FIXED", correction)
        self.assertIn("no pre-fix model was executed", correction)

    def test_narrow_review_only_candidate_patch_hashes_and_scope(self):
        candidates = ROOT / "verification/maintainer-triage/candidates"
        hashes = {
            "11318/main.patch": "117a58efd853706dfbe9be9da03bc4b4dabe115dc157f591405ef3e90ee592d8",
            "11318/release4.3.patch": "aa3e07f6f00cd077a85e11766efd610f128cce1eb05c255b1c9a872c4c105ada",
            "11320/guard.patch": "e37ff1bc97996c400a3cc8c4694da50ef457f862f0c3d43939c5755010dff9c7",
            "11324/main.patch": "8e758f567ad6dc4c6698d50212b6d712a93a9851ece525341341c5d765d0e2d2",
            "11324/release4.3.patch": "ba45ca769d1ebeadc0137b5e7d76171ce2931873de7775456755c7a8e80cc40e",
        }
        for name, sha in hashes.items():
            with self.subTest(name=name):
                self.assertEqual(hashlib.sha256((candidates / name).read_bytes()).hexdigest(), sha)
        self.assertEqual(touched_files(candidates / "11320/guard.patch"),
                         {"network/qubes-ipv4.nft", "network/qubes-ipv6.nft"})
        self.assertEqual(touched_files(candidates / "11324/main.patch"),
                         {"qubesappmenus/__init__.py", "qubesappmenus/tests.py"})
        stdout = (candidates / "11320/logs/10-run-all.txt").read_text()
        self.assertEqual(stdout.count("pre-fix fails exactly as expected"), 6)
        self.assertEqual(stdout.count("post-fix passes"), 6)
        self.assertIn("overall status=0", stdout)

    def test_upstream_ref_inventory_is_23_read_only_refs_not_packages(self):
        import json
        data = json.loads((ROOT / "verification/maintainer-triage/upstream-refs-2026-12-02.json").read_text())
        self.assertEqual(len(data["repos"]), 23)
        self.assertTrue(all(item["freshness"] == "tracking-current" and
                            item["upstream_sha"] == item["local_tracking_sha"]
                            for item in data["repos"]))
        self.assertIn("no fetch, package check", data["method"])

    def test_retired_netback_diff_exhibits_the_whole_header_deletion(self):
        archive = ROOT / "patches/fourth-pass/withdrawn/16-UNSAFE-linux-xen-netback-mcast-xdp-hash-fixes.patch"
        self.assertRegex(archive.read_text(), r"@@ -1,442 \+0,0 @@")
        active = ROOT / "patches/fourth-pass/16-linux-xen-netback-mcast-xdp-hash-fixes.patch"
        self.assertNotRegex(active.read_text(), r"@@ -1,442 \+0,0 @@")

    def test_link_parser_ignores_code_fences(self):
        source = "before [good](README.md)\n```shell\n[wrong](secret-key)\n```\nafter [good2](traces/README.md)\n"
        self.assertEqual(list(document_links(source)), ["README.md", "traces/README.md"])

    def test_live_panic_excerpt_has_original_provenance_and_no_vm_machine_id(self):
        text = (ROOT / "traces/25-live-netback-m4-01-pre-fix-kernel-panic.txt").read_bytes()
        self.assertEqual(hashlib.sha256(text).hexdigest(),
                         "648a1e11f7014f4136a8f8f2c152a3fc0008fe97a153784aec3441c94a059851")
        self.assertIn(b"Kernel panic - not syncing", text)
        self.assertNotIn(b"systemd.machine_id", text)


if __name__ == "__main__":
    unittest.main()
