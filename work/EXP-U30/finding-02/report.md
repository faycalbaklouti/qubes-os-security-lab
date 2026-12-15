# Salt beginner's guide: sys-backup's firewall rules can silently stay off until the next reboot

> **tracker-only: forum guide, the user decides whether to post.** Guide: "Qubes Salt Beginner's Guide" (forum topic 20126, 16,687 views on 13 Dec 2026), section 3.4 "Making remote backups". Kind: functional/hardening, no attacker needed. Proposed severity: LOW.

**What a normal user should know:** Section 3.4 sets sys-backup's firewall by writing `/var/lib/qubes/appvms/sys-backup/firewall.xml` directly with Salt's `file.managed`. qubesd reads that file only the first time it needs the qube's rules after qubesd starts. If sys-backup already ran (which is what happens when you follow section 3.3 first), qubesd keeps the old allow-everything rules until both qubesd and sys-backup restart, normally at the next reboot. Until then sys-backup can reach any host, while the guide says it can only reach the cloud server. `qvm-firewall --reload` does not change that.

## What the guide does

```yaml
backup--set-firewall-rules:
  file.managed:
    - name: {{ backup.source }}/appvms/sys-backup/firewall.xml
    - source: salt://backup/files/firewall.xml
    - template: jinja
```

The guide describes this state as restricting sys-backup to the cloud storage's domain (accept that domain, DNS and ICMP, drop the rest). Section 3.3 (local backups) creates the same sys-backup without rules, and its `configure.sls` starts the qube with `qvm-run`.

## What happens (lab, Qubes OS 4.3.2)

| Flow | Rules qubesd uses (`qvm-firewall ... list`) | Rules in sys-firewall (QubesDB) | `curl https://www.qubes-os.org/` from the qube |
|---|---|---|---|
| Section 3.4 only, fresh qube | the four guide rules | the four guide rules | refused (`exit=7`) |
| Section 3.3 first (the qube ran once, nothing else read its rules), then 3.4, qube restarted | `accept` (everything) | `action=accept` | `200` |
| ... then `qvm-firewall --reload` with the qube running | `accept` (everything) | `action=accept` | `200` |
| Section 3.3 first, then 3.4, then restart qubesd (qube still running) | the four guide rules | `action=accept` | `200` |
| ... and restart the qube too (what a reboot gives) | the four guide rules | the four guide rules | refused (`exit=7`) |
| Same flow, rules set with the `qvm.firewall` Salt state instead | the four guide rules, at once | the four guide rules | refused (`exit=7`) |

`example.com` (the allowed domain in the test) returned `200` in every row, so the network path worked throughout.

Why: qubesd keeps each qube's rules in memory from the first time it needs them. The `firewall` property creates and loads them once (qubes-core-dom0 4.3.53 as installed, `/usr/lib/python3.13/site-packages/qubes/vm/mix/net.py:779-783`, and `qubes/firewall.py:528` `load()` reads `firewall.xml`). Starting a qube needs them, because `on_pre_spawn` calls `reload_firewall_for_vm` (`net.py:767-775`), and so does `qvm-firewall ... list`. `admin.vm.firewall.Reload` only fires `firewall-changed` with the rules already in memory (`qubes/api/admin.py:1821-1832`). A new qubesd process re-reads the file, but it doesn't push rules for qubes that are already running. That is why, after a qubesd restart, `qvm-firewall` shows the new rules while the running qube is still unrestricted. (Excerpts in `../lab/interactive-checks.txt`. The lab's qubesd files are `rpm -V` clean apart from `__pycache__`, and the `.pyc` headers match the packaged sources: `poc/pyc-check.log`.)

## Am I affected?

In dom0:

```bash
grep -o 'dsthost">[^<]*' /var/lib/qubes/appvms/sys-backup/firewall.xml
qvm-firewall sys-backup list
qvm-run -p sys-backup 'curl -sS -o /dev/null --max-time 15 -w "%{http_code}\n" https://www.qubes-os.org/'
```

You are affected if the file names your cloud domain but `qvm-firewall` shows a single `accept` row, or if the `curl` prints a status code instead of failing.

## Workaround

Set the rules through qubesd. In `/srv/user_salt/backup/init.sls`, replace the `file.managed` state with the `qvm.firewall` state from `qubes-mgmt-salt-dom0-qvm` (form tested in the lab):

```yaml
sys-backup:
  qvm.firewall:
    - set:
      - action=accept dsthost={{ backup.domain }}
      - action=accept specialtarget=dns
      - action=accept proto=icmp
      - action=drop
```

To fix a running system at once without Salt: `qvm-firewall sys-backup reset`, then `qvm-firewall sys-backup add accept dsthost=<cloud domain>`, `qvm-firewall sys-backup add accept specialtarget=dns`, `qvm-firewall sys-backup add accept proto=icmp` and `qvm-firewall sys-backup add drop`. Each `qvm-firewall` call applies immediately.

## Verify

```bash
qvm-firewall sys-backup list    # four rows: accept <domain>, accept dns, accept icmp, drop
qvm-run -p sys-backup 'curl -sS -o /dev/null --max-time 15 -w "%{http_code}\n" https://www.qubes-os.org/'   # must fail
```

## Scope and evidence

- Lab: private nested Qubes OS 4.3.2 on aws3 (qubes-core-dom0 4.3.53, qubes-mgmt-salt-dom0-qvm 4.3.8, qubes-mgmt-salt 4.2.4), KSM on at L0, dom0 boot_id `d4945ae8-e0a9-4030-8d30-4fa6e14f970c`. Raw logs: `poc/t2.log` (scenarios A, B, C), `poc/t2b.log` (clean 3.3-then-3.4 run), `poc/salt-*.log`, `poc/pyc-check.log`; script `poc/t2-salt-firewall.sh`, `poc/t2b-salt-firewall-clean.sh`.
- Differences from the guide: qubes named `e2e-u30-sb*` (lab naming rule), template `debian-13-xfce` instead of `debian-12`, allowed domain `example.com`, the dom0 package and Wyng install states left out (they don't touch the firewall), and `qrexec_timeout` raised for the nested lab.
- This is not a Qubes bug. qubesd does not watch `firewall.xml`, and the supported interfaces are `qvm-firewall`, the Admin API and the `qvm.firewall` state.
- The rest of the guide's backup design inherits advisory 55 (Wyng archive swap, upstream `tasket/wyng-backup#311`): whoever controls sys-backup or the cloud storage can replace the encrypted archive with an unencrypted one. The guide's states run `wyng ... --unattended` through `qubesctl` without `--show-output`, so Wyng's one-line "Un-encrypted archive" notice is not shown. That part is source-only here.
