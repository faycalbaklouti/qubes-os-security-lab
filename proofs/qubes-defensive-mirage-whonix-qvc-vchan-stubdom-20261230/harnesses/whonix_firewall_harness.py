#!/usr/bin/env python3
"""Checks for whonix-firewall: generated nft rules and firewall-restarter.

Usage: REPO_DIR=<whonix-firewall checkout> python3 whonix_firewall_harness.py

The firewall scripts run with --dry-run on rewritten paths, and the generated
rules go through the real `nft --check`. firewall-restarter runs with fake
inotifywait and systemctl commands.
"""
import os
import select
import subprocess
import tempfile
import unittest
from pathlib import Path

REPO_DIR = Path(os.environ["REPO_DIR"])
TIMEOUT = 20


def make_exec(path, text):
    path.write_text(text)
    path.chmod(0o755)


class Sandbox:
    """Copies of the firewall scripts with their absolute paths rewritten."""

    def __init__(self, tmp):
        self.tmp = Path(tmp)
        self.bin = self.tmp / "bin"
        self.conf = self.tmp / "etc_whonix_firewall.d"
        self.var = self.tmp / "var_lib_whonix_firewall"
        self.helpers = self.tmp / "usr/libexec/helper-scripts"
        for d in (self.bin, self.conf, self.var, self.helpers):
            d.mkdir(parents=True)
        (self.helpers / "strings.bsh").write_text(
            'output_trim() { printf "%s" "${1:-}"; }\n'
        )
        self.ws_marker = self.tmp / "workstation"
        self.gw_marker = self.tmp / "gateway"
        self.qubes_marker = self.tmp / "marker-vm"
        self.qubes_marker.write_text("4.3\n")
        make_exec(self.bin / "safe-rm", '#!/bin/sh\nexec rm "$@"\n')
        make_exec(self.bin / "nft", '#!/bin/sh\nexec /usr/sbin/nft "$@"\n')
        self.firewall_common = self.tmp / "firewall-common"
        self.copy("usr/libexec/whonix-firewall/firewall-common", "firewall-common")
        for name in ("workstation", "gateway"):
            self.copy(
                f"etc/whonix_firewall.d/30_whonix_{name}_default.conf",
                f"etc_whonix_firewall.d/30_whonix_{name}_default.conf",
            )
        self.env = {
            **os.environ,
            "PATH": f"{self.bin}:{os.environ['PATH']}",
            "HELPER_SCRIPTS_PATH": str(self.tmp),
            "TOR_USER": "108",
            "SDWDATE_USER": "109",
            "USER_USER": "1000",
        }

    def rewrite(self, text):
        for old, new in (
            ("/usr/libexec/whonix-firewall/firewall-common", self.firewall_common),
            ("/etc/whonix_firewall.d", self.conf),
            ("/usr/local/etc/whonix_firewall.d", self.tmp / "local_conf.d"),
            ("/var/lib/whonix-firewall", self.var),
            ("/usr/sbin/nft", self.bin / "nft"),
            ("/usr/share/anon-ws-base-files/workstation", self.ws_marker),
            ("/usr/share/anon-gw-base-files/gateway", self.gw_marker),
            ("/usr/share/qubes/marker-vm", self.qubes_marker),
            ("/run/sdwdate", self.tmp / "run_sdwdate"),
            ("/run/updatesproxycheck", self.tmp / "run_updatesproxycheck"),
        ):
            text = text.replace(old, str(new))
        return text

    def copy(self, relpath, dest):
        target = self.tmp / dest
        target.parent.mkdir(parents=True, exist_ok=True)
        text = (REPO_DIR / relpath).read_text()
        make_exec(target, self.rewrite(text))
        return target

    def dry_run(self, script, *args):
        proc = subprocess.run(
            ["bash", str(script), "--dry-run", *args],
            env=self.env, capture_output=True, text=True, timeout=TIMEOUT,
        )
        self.proc = proc
        return (self.var / "firewall.nft").read_text()

    def nft_check(self):
        return subprocess.run(
            ["nft", "--check", "--file", str(self.var / "firewall.nft")],
            capture_output=True, text=True,
        )

    def qubesdb(self, **entries):
        """Fake qubesdb-read: a missing key fails, a value is printed."""
        lines = ["#!/bin/sh", 'case "$1" in']
        for key, value in entries.items():
            lines.append(f"  /qubes-{key.replace('_', '-')}) printf '%s' '{value}' ;;")
        lines += ["  *) exit 1 ;;", "esac", ""]
        make_exec(self.bin / "qubesdb-read", "\n".join(lines))


class WorkstationDns(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self._tmp.cleanup)
        self.sb = Sandbox(self._tmp.name)
        self.sb.ws_marker.write_text("")
        self.script = self.sb.copy(
            "usr/bin/whonix-workstation-firewall", "whonix-workstation-firewall"
        )

    def dns_rules(self, **qubesdb):
        self.sb.qubesdb(gateway="10.137.0.1", **qubesdb)
        rules = self.sb.dry_run(self.script)
        self.assertEqual(self.sb.proc.returncode, 0, self.sb.proc.stderr)
        return rules

    def test_one_dns_server_does_not_open_udp_53(self):
        rules = self.dns_rules(primary_dns="10.139.1.1")
        self.assertIn(
            "output ip daddr 10.139.1.1 udp dport 53 counter accept", rules
        )
        self.assertNotIn("output udp dport 53 counter accept", rules)

    def test_no_dns_server_keeps_the_fallback(self):
        rules = self.dns_rules()
        self.assertIn("output udp dport 53 counter accept", rules)

    def test_empty_dns_entry_gives_valid_rules(self):
        rules = self.dns_rules(primary_dns="10.139.1.1", secondary_dns="")
        self.assertNotIn("daddr  udp", rules)
        check = self.sb.nft_check()
        self.assertEqual(check.returncode, 0, check.stderr)


class GatewayExternalUdp(unittest.TestCase):
    def test_udp_ports_and_open_all_stay_on_the_external_interfaces(self):
        with tempfile.TemporaryDirectory() as tmp:
            sb = Sandbox(tmp)
            sb.gw_marker.write_text("")
            script = sb.copy("usr/bin/whonix-gateway-firewall", "whonix-gateway-firewall")
            (sb.conf / "50_test.conf").write_text(
                'EXT_IF="eth0 wlan0"\n'
                'EXTERNAL_UDP_OPEN_PORTS="51820"\n'
                'EXTERNAL_OPEN_ALL="true"\n'
            )
            sb.qubesdb(gateway="10.137.0.1")
            rules = sb.dry_run(script).splitlines()
            self.assertEqual(sb.proc.returncode, 0, sb.proc.stderr)
            udp = [l for l in rules if "udp dport 51820 counter accept" in l]
            self.assertEqual(len(udp), 2)
            self.assertTrue(all("iifname" in l for l in udp), udp)
            self.assertNotIn("add rule inet filter input counter accept", rules)


class Restarter(unittest.TestCase):
    """firewall-restarter must see a trigger file created before its watch."""

    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self._tmp.cleanup)
        self.sb = Sandbox(self._tmp.name)
        tmp = self.sb.tmp
        self.script = self.sb.copy(
            "usr/libexec/whonix-firewall/firewall-restarter", "firewall-restarter"
        )
        self.started = tmp / "started.fifo"
        self.gate = tmp / "gate.fifo"
        os.mkfifo(self.started)
        os.mkfifo(self.gate)
        self.calls = tmp / "systemctl-calls"
        self.calls.write_text("")
        make_exec(self.sb.bin / "chown", "#!/bin/sh\n")
        make_exec(
            self.sb.bin / "systemctl",
            f'#!/bin/sh\necho "$*" >> {self.calls}\n',
        )
        # Fake inotifywait: tell the test it started, wait for the gate, say
        # that the watches are set up (unless --quiet) and report one event
        # when the options ask for it, then exit.
        make_exec(
            self.sb.bin / "inotifywait",
            f"""#!/bin/bash
echo started > {self.started}
read -r _ < {self.gate}
case " $* " in *" --quiet "*) ;; *) echo "Watches established." >&2 ;; esac
case "$*" in *moved_to*) [ -n "$FAKE_EVENT" ] && echo "$FAKE_EVENT" ;; esac
exit 0
""",
        )

    def run_restarter(self, create_before_gate=None, event=None):
        env = dict(self.sb.env)
        if event:
            env["FAKE_EVENT"] = event
        proc = subprocess.Popen(
            ["bash", str(self.script)], env=env,
            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
        )
        self.addCleanup(proc.kill)
        with open(self.started, "rb", buffering=0) as fifo:
            ready, _, _ = select.select([fifo], [], [], TIMEOUT)
            self.assertTrue(ready, "inotifywait was not started")
            fifo.read()
        if create_before_gate:
            create_before_gate.parent.mkdir(parents=True, exist_ok=True)
            create_before_gate.write_text("")
        with open(self.gate, "wb", buffering=0) as fifo:
            fifo.write(b"go\n")
        proc.wait(timeout=TIMEOUT)
        return self.calls.read_text()

    def test_file_created_before_the_watches_is_noticed(self):
        calls = self.run_restarter(
            create_before_gate=self.sb.tmp / "run_sdwdate/first_success"
        )
        self.assertIn("restart whonix-firewall", calls)

    def test_no_trigger_file_does_not_restart(self):
        calls = self.run_restarter()
        self.assertNotIn("restart", calls)

    def test_file_renamed_into_place_is_noticed(self):
        calls = self.run_restarter(
            event=str(self.sb.tmp / "run_sdwdate/first_success")
        )
        self.assertIn("restart whonix-firewall", calls)


if __name__ == "__main__":
    unittest.main(verbosity=2)
