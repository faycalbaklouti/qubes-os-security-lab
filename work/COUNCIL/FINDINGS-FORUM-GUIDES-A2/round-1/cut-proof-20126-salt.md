# Salt beginner's guide: sys-backup's firewall rules can stay off until qubesd and the qube restart

The forum guide "Qubes Salt Beginner's Guide" ([topic 20126](https://forum.qubes-os.org/t/20126)) promises in its section 3.4 that sys-backup can reach only the cloud storage domain. If sys-backup already ran, it can reach any host until the next reboot. The section writes the rules into `/var/lib/qubes/appvms/sys-backup/firewall.xml` with the Salt file state.  Section 3.3 starts sys-backup, so following it first leaves the allow-all rules in effect until both qubesd and the qube restart. `qvm-firewall --reload` doesn't change that.

The problem is in the guide, not Qubes OS. qubesd doesn't watch the rules file, and the supported ways to set rules apply at once: the `qvm-firewall` tool, the Admin API and the Salt firewall state. No attacker is needed, so it isn't a security issue. The user decides whether to notify the guide's authors. Nobody posted to the forum.

## What was shown

Each flow ran the guide's states with `qubesctl` on a separate Qubes OS 4.3.2 test qube. After each step, `qvm-firewall <qube> list` showed qubesd's rules and QubesDB showed sys-firewall's rules. Inside the qube, `curl` checked a site the rules should block. The results come from the 13 December 2026 report. The original logs are gone (see Records).

| Flow | Rules qubesd holds | Rules in sys-firewall | `curl https://www.qubes-os.org/` from the qube |
|---|---|---|---|
| Section 3.4 only, fresh qube | the four rules of the guide | the four rules | refused (`exit=7`) |
| Section 3.3 first (the qube ran once, nothing else read its rules), then 3.4, qube restarted | `accept` for everything | `action=accept` | `200` |
| ... then `qvm-firewall --reload` with the qube running | `accept` for everything | `action=accept` | `200` |
| Section 3.3 first, then 3.4, then qubesd restarted (qube still running) | the four rules | `action=accept` | `200` |
| ... and the qube restarted too (what a reboot gives) | the four rules | the four rules | refused (`exit=7`) |
| Same 3.3-then-3.4 flow, rules set with the Salt firewall state instead | the four rules, at once | the four rules | refused (`exit=7`) |

`example.com`, the allowed domain in the test, returned `200` in every row, so the network path worked throughout.

qubesd loads the file into memory the first time it needs the qube's rules, including when starting the qube or listing its rules. The Admin API reload only resends the cached rules. Restarting qubesd reloads the file but doesn't push rules to running qubes. The [checks record](../forum__guides__top10-dom0-xen-policy-checks/README.md) quotes the installed dom0 code in its interactive checks file. `rpm -V` reported the qubesd package unchanged apart from Python caches, and `pyc-check.py` showed that those caches match the packaged sources.

## Setup

Qubes OS 4.3.2 in a KVM virtual machine, KSM on at the host. dom0 with qubes-core-dom0 4.3.53, qubes-mgmt-salt 4.2.4 and qubes-mgmt-salt-dom0-qvm 4.3.8. 

Differences from the guide:

- Each flow used a separate qube instead of `sys-backup`. The scripts replace the lab prefix with `test-` (`test-sba` for scenario A).
- Template debian-13-xfce instead of debian-12.
- `example.com` as the allowed domain.
- The tests omitted the dom0 package and Wyng install states because neither affects the firewall.
- A longer `qrexec_timeout`, for the slow virtual machine.

Placeholders replace lab host names and addresses.

## How to reproduce

1. Apply section 3.3's state to create and start the qube.
2. Apply section 3.4's state to write the rules file.
3. Restart the qube, then run `qvm-firewall <qube> list` and `qvm-run -p <qube> 'curl -sS -o /dev/null --max-time 15 -w "%{http_code}\n" https://www.qubes-os.org/'`.
4. Expect a single `accept` row and `200`. Restart qubesd and the qube, and expect the four rules and a failed `curl`.

## Check your own system

In dom0:

```bash
grep -o 'dsthost">[^<]*' /var/lib/qubes/appvms/sys-backup/firewall.xml
qvm-firewall sys-backup list
qvm-run -p sys-backup 'curl -sS -o /dev/null --max-time 15 -w "%{http_code}\n" https://www.qubes-os.org/'
```

You are affected if the file names your cloud domain but the second command shows a single accept row, or if the third command prints a status code instead of failing.

In the guide's backup state file, replace the file state with the Salt firewall state tested in scenario C. This sets the rules through qubesd:

```yaml
sys-backup:
  qvm.firewall:
    - set:
      - action=accept dsthost={{ backup.domain }}
      - action=accept specialtarget=dns
      - action=accept proto=icmp
      - action=drop
```

Without Salt, each of these commands applies at once:

```bash
qvm-firewall sys-backup reset
qvm-firewall sys-backup add accept dsthost=<cloud domain>
qvm-firewall sys-backup add accept specialtarget=dns
qvm-firewall sys-backup add accept proto=icmp
qvm-firewall sys-backup add drop
```

Afterwards the list shows the four rows and the `curl` above fails.

## Not tested

- The rest of the backup design of the guide. It inherits the archive swap described in [advisory 55](../../advisories/02-outside-threat-model-worth-fixing/55-HIGH-COMMUNITY-wyng-backup-plaintext-downgrade-wyng-util-qubes-securedrop-and-tfc.md). The guide runs Wyng unattended through `qubesctl` without showing its output, so the one-line notice Wyng prints for an unencrypted archive wouldn't be seen. That was read in the guide, not run.
- Bare metal, and a dom0 with the newest `security-testing` packages.

## Records

| File | What it is |
|---|---|
| `t2-salt-firewall.sh` | Scenarios A, B and C: the states of the guide as they were applied, and after each step the rules in qubesd, the rules in sys-firewall and the `curl` checks |
| `t2b-salt-firewall-clean.sh` | Scenario B repeated on a qube that nothing queried between section 3.3 and 3.4 |
| `pyc-check.py` | The check that the Python caches installed in dom0 match the packaged qubesd sources |

The run logs, Salt output and cache check result are unavailable. The lab was removed on 13 December when the audit ended, and the host that held the copies of its logs was rebuilt on 16 December. The 13 December report quotes those logs. The reproduction steps give the expected output on any Qubes OS 4.3.2 system.

Models used: finding and lab reproduction by Claude Opus 5.5, no independent verification, text of this page by Claude Fable 5.1.

Written with AI assistance.
