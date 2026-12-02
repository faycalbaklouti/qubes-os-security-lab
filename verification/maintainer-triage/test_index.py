"""Small regression tests for the public triage index guard (no network)."""

import unittest
import hashlib

from check_index import EXPECTED, ROOT, document_links, linked_issue_numbers, touched_files


class TriageIndexTests(unittest.TestCase):
    def test_exact_issue_inventory_includes_log_only_reference(self):
        self.assertEqual(linked_issue_numbers(), EXPECTED)
        self.assertIn(9084, EXPECTED)

    def test_patch_23_does_not_claim_to_fix_xside(self):
        patch = ROOT / "patches/fourth-pass/23-qubes-gui-daemon-setuid-prop-overflow-and-pacat.patch"
        self.assertEqual(touched_files(patch), {"pulse/pacat-simple-vchan.c"})

    def test_patch_26_only_changes_the_actual_overflow(self):
        patch = ROOT / "patches/fourth-pass/26-qubes-gui-daemon-cardinal-overflow.patch"
        self.assertEqual(touched_files(patch), {"gui-daemon/xside.c"})

    def test_withdrawn_patches_are_non_applicable_with_preserved_archives(self):
        cases = (
            ("third-pass", "03-qubes-core-admin-firewall-restore-devices.patch", "03-UNSAFE-qubes-core-admin-firewall-restore-devices.patch"),
            ("third-pass", "05-qubes-core-agent-linux-firewall-and-nftables.patch", "05-UNSAFE-qubes-core-agent-linux-firewall-and-nftables.patch"),
            ("fourth-pass", "10-xen-419-xenstored-domain-uaf-and-libxenvchan-init.patch", "10-UNSAFE-xen-419-xenstored-domain-uaf-and-libxenvchan-init.patch"),
            ("fourth-pass", "16-linux-xen-netback-mcast-xdp-hash-fixes.patch", "16-UNSAFE-linux-xen-netback-mcast-xdp-hash-fixes.patch"),
            ("fourth-pass", "17-linux-xen-pciback-and-scsiback-fixes.patch", "17-UNSAFE-linux-xen-pciback-and-scsiback-fixes.patch"),
            ("fourth-pass", "22-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.patch", "22-UNSAFE-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.patch"),
            ("fourth-pass", "24-qubes-gui-agent-linux-clipboard-and-window-flags.patch", "24-INCOMPLETE-qubes-gui-agent-linux-clipboard-and-window-flags.patch"),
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
