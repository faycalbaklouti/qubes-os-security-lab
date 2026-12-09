"""Tests that qubes-iptables loads the IPv6 rules matching the IPv6 setting."""

import os
import subprocess
import tempfile
import unittest

NETWORK_DIR = os.path.join(
    os.path.dirname(os.path.abspath(__file__)), "..", "network"
)


class TestQubesIptables(unittest.TestCase):
    def run_qubes_iptables(self, qubesdb_status):
        with open(
            os.path.join(NETWORK_DIR, "qubes-iptables"), encoding="utf-8"
        ) as script:
            source = script.read()
        with tempfile.TemporaryDirectory() as tmp:
            bindir = os.path.join(tmp, "bin")
            etcdir = os.path.join(tmp, "etc")
            os.mkdir(bindir)
            os.mkdir(etcdir)
            for name in (
                "qubes-ipv4.nft",
                "qubes-ipv6.nft",
                "qubes-ipv6-disabled.nft",
            ):
                with open(
                    os.path.join(etcdir, name), "w", encoding="ascii"
                ) as rules:
                    rules.write("# dummy\n")
            log = os.path.join(tmp, "nft.log")
            stubs = {
                "nft": f'echo "$2" >> {log}\n',
                "qubesdb-read": f"exit {qubesdb_status}\n",
            }
            for name, body in stubs.items():
                with open(
                    os.path.join(bindir, name), "w", encoding="ascii"
                ) as stub:
                    stub.write("#!/bin/sh\n" + body)
                os.chmod(os.path.join(bindir, name), 0o755)
            test_script = os.path.join(tmp, "qubes-iptables")
            with open(test_script, "w", encoding="utf-8") as script:
                script.write(
                    source.replace(
                        "IPTABLES_DATA_DIR=/etc/qubes",
                        "IPTABLES_DATA_DIR=" + etcdir,
                    ).replace(
                        "/sbin/$IPTABLES", os.path.join(bindir, "nft")
                    )
                )
            env = dict(
                os.environ, PATH=bindir + ":" + os.environ.get("PATH", "")
            )
            result = subprocess.run(
                ["bash", test_script, "start"],
                env=env,
                capture_output=True,
                text=True,
                timeout=60,
                check=False,
            )
            self.assertEqual(
                result.returncode, 0, result.stdout + result.stderr
            )
            with open(log, encoding="utf-8") as loaded:
                return [
                    os.path.basename(path)
                    for path in loaded.read().splitlines()
                ]

    def test_000_ipv6_disabled_loads_disabled_rules(self):
        self.assertEqual(
            self.run_qubes_iptables(qubesdb_status=2),
            ["qubes-ipv4.nft", "qubes-ipv6-disabled.nft"],
        )

    def test_010_ipv6_enabled_loads_ipv6_rules(self):
        self.assertEqual(
            self.run_qubes_iptables(qubesdb_status=0),
            ["qubes-ipv4.nft", "qubes-ipv6.nft"],
        )


if __name__ == "__main__":
    unittest.main()
