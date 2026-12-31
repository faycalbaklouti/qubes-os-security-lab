#!/usr/bin/env python3
"""Follows firewall rules from qubesd (core-admin) to nft in the net qube.

Each rule is parsed by qubes.firewall.Rule, serialized the way qubesd writes
it to QubesDB, read back by qubesagent.firewall and turned into nft input,
which `nft -c` then checks. A rule is fine when qubesd refuses it or when the
net qube builds valid nft rules that also reject the DNS traffic of a drop rule.

Environment: CORE_ADMIN, CORE_AGENT_LINUX and CORE_QREXEC are checkouts of
qubes-core-admin, qubes-core-agent-linux and qubes-core-qrexec.
"""
import os
import subprocess
import sys

CORE_ADMIN = os.environ["CORE_ADMIN"]
AGENT = os.environ["CORE_AGENT_LINUX"]
sys.path[:0] = [
    CORE_ADMIN,
    os.path.join(CORE_ADMIN, "test-packages"),
    os.environ["CORE_QREXEC"],
    AGENT,
    os.path.join(AGENT, "test-packages"),
]

import qubes.firewall  # noqa: E402
import qubesagent.firewall  # noqa: E402

NFT_HEAD = (
    "table ip qubes-firewall {\n"
    "  set dns-addr { type ipv4_addr; }\n"
    "  chain qbs-10-137-0-5 {}\n"
    "}\n"
)


# the worker only needs QubesDB to read rules, which this harness does not do
qubesagent.firewall.qubesdb.QubesDB = lambda *args: None


class Worker(qubesagent.firewall.NftablesWorker):
    def dns_addresses(self, family=None):
        return ["10.139.1.1"]


def nft_check(nft_input):
    run = subprocess.run(
        ["nft", "-c", "-f", "/dev/stdin"],
        input=NFT_HEAD + nft_input, capture_output=True, text=True)
    return run.returncode, run.stderr.strip()


def through_the_net_qube(api_rule):
    """Returns the nft input for a rule line, or None when qubesd refuses it"""
    try:
        rule = qubes.firewall.Rule.from_api_string(api_rule)
    except ValueError:
        return None
    # the same parsing as FirewallWorker.read_rules()
    parsed = dict(elem.split("=") for elem in rule.rule.split(" "))
    worker = Worker()
    nft_input, _ = worker.prepare_rules(
        "qbs-10-137-0-5", [parsed, {"action": "drop"}], 4)
    return nft_input


def main():
    failures = 0
    cases = [
        ("proto icmp with specialtarget dns",
         "action=accept proto=icmp specialtarget=dns", None),
        ("network with a leading zero in the prefix",
         "action=accept dst4=1.2.3.4/08", None),
        ("drop rule for DNS with a port range around 53",
         "action=drop proto=udp dstports=1-1024 specialtarget=dns",
         "@dns-addr udp dport 53 reject with icmp type admin-prohibited"),
    ]
    for name, api_rule, must_contain in cases:
        nft_input = through_the_net_qube(api_rule)
        if nft_input is None:
            print("ok: {}: refused by qubesd".format(name))
            continue
        status, err = nft_check(nft_input)
        if status != 0:
            failures += 1
            print("FAIL: {}: nft -c exit status {}: {}".format(
                name, status, err.splitlines()[0]))
        elif must_contain and must_contain not in nft_input:
            failures += 1
            print("FAIL: {}: the drop rule is missing from the nft input".format(name))
        else:
            print("ok: {}: nft accepts the rules".format(name))
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
