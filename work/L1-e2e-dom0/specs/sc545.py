from common import *
RAW = "/srv/qubes-lab/runs/completion-20261212/L1-e2e-dom0/raw/"
build = """# python3-qubesadmin / qubes-core-admin-client built the way they ship: rpmbuild of
# rpm_spec/qubes-core-admin-client.spec.in in a Fedora 41 container. Check of the method: rebuilding tag v4.3.36
# gives the same file digests as the signed 4.3.36 packages (except .pyc/docs).
# The PR targets main (4.4.3), which needs qubes-core-dom0 >= 4.4.1 and qubes-core-qrexec >= 4.4.2, so the PR was
# ported to release4.3 (v4.3.36): five hunks did not apply because main has extra context (max_size accounting,
# extract_error); the PR's own changed lines were applied by hand. A sorted diff of the changed lines against the
# PR differs only in that main-only context (vms_max_size, one reformatted list comprehension).
before: signed python3-qubesadmin-4.3.36-1.fc41 + qubes-core-admin-client-4.3.36-1.fc41 (as installed)
after:  bp545 = v4.3.36 + port of PR head c2630eefbd87e9b6d7570447b4bb218dd5d7ca7c -> 47d19be759f3432ae67b4fb9fdfafa5ce98d410a
  python3-qubesadmin-4.3.36-1.l1bp545.fc41.noarch.rpm       sha256 a8adbf0921c965be6eda6fa1c2961ad2243c6131859791dc6291f94662d59dfc
  qubes-core-admin-client-4.3.36-1.l1bp545.fc41.noarch.rpm  sha256 51896caf88e6943a34055c92df56eb5d08395daefe65f5310a644e54d3255ca5
# each arm: rpm -Uvh --oldpackage --replacepkgs <both rpms>; restore: the signed 4.3.36 rpms, rpm -V clean
# test backups: one honest qvm-backup of e2e-l1-bk5 (5 MiB random marker, one firewall rule), and copies made by
# craft545.py (in raw/): private.img removed; backup-header.hmac scrypt header set to N=2^14 r=8 p=2^14 (checksum
# fixed); firewall.xml.000 re-encrypted with the real passphrase around data that is not a tar; qubes.xml.000
# re-encrypted with a 40 MiB qubes.xml (valid XML plus a long comment); a repacked honest copy as control.
"""
readme = f"""# QubesOS/qubes-core-admin-client#545: end-to-end test

PR: https://github.com/QubesOS/qubes-core-admin-client/pull/545 ("backup/restore: bound scrypt and xml, track tar
errors"), head `c2630eefbd87e9b6d7570447b4bb218dd5d7ca7c`, base `main`. Tested 2026-12-12 12:17-12:20 UTC.

Evidence tier: live, bare metal, with a release4.3 port of the PR (see Build): `main` needs qubes-core-dom0 4.4 and
qrexec 4.4, which a 4.3.2 dom0 doesn't have. So this tests the PR's changes on 4.3.36, not the exact `main` head.
KSM: off in dom0.

Environment: {ENV}

## What was run (dom0)

`qvm-backup-restore --verify-only --passphrase-file pass <backup>` for each backup (60 s limit for the scrypt case),
then a full restore of the honest backup with `--rename-conflicting`.

| backup | stock 4.3.36 | with the PR |
|---|---|---|
| honest | exit 0, `Done.` | exit 0, `Done.` |
| repacked honest (control) | exit 0 | exit 0 |
| `private.img` removed | exit 0, `Done.` | exit 1, `Backup is missing expected files: vm37/private.img` |
| `firewall.xml.000` not a tar (correctly encrypted) | exit 0, `Done.` | exit 1, `Failed to extract: .../vm37/firewall.xml.000` |
| 40 MiB `qubes.xml` | exit 1, lxml traceback `Comment too big found` | exit 1, `Failed to extract: qubes.xml.000` (size limit, before parsing) |
| header scrypt N=2^14, p=2^14 | still running scrypt after 60 s, killed by the timeout | exit 1 after 0.4 s |
| full restore of the honest backup | exit 0; marker sha256 matches, firewall rule restored | same |

Observation on the scrypt row: with the PR the rejection is quick, but the message shown is the generic
`Corrupted backup header (hmac verification failed). Is the password correct?`. The PR's own message ("scrypt
parameters ... are out of range ..., use --ignore-scrypt-limits if you trust this backup") is not shown for the
backup header, because the header check loop turns every exception into that generic error (it is logged at debug
level only). For other files the specific message would show. This is a usability point, not a functional failure.

Restore: signed 4.3.36 packages reinstalled, `rpm -V python3-qubesadmin qubes-core-admin-client` clean, restored
test qubes removed.

## Not covered

The exact `main` head was not installed (dependency chain, see above). Paranoid-mode restore with these backups
was not run.

Files: `raw/run-c545.log` (this run), `raw/run-c545-badflag.log` (a first attempt that only failed on a wrong `-y`
option of the test script), `raw/craft545.py`, `traces.md`.
"""
tested = """Tested on a bare-metal Qubes OS 4.3.2 machine with this PR ported to release4.3 (python3-qubesadmin 4.3.36; `main` needs a 4.4 dom0), built as RPMs, against the signed 4.3.36. `qvm-backup-restore --verify-only` said `Done.` (exit 0) for a backup without the qube's `private.img` and for one whose `firewall.xml` archive is not a tar; with the PR they fail with `Backup is missing expected files: vm37/private.img` and `Failed to extract: .../firewall.xml.000`. A header with scrypt N=2^14, p=2^14 kept stock busy past a 60 s limit and is rejected in 0.4 s with the PR (shown as the generic "Corrupted backup header" message). Honest backups verify, and a full restore gives the same marker file and firewall rule in both runs. Raw log and traces: <PROOF_URL>"""
extra = [["Regression check after the run: the restored qubes (stock arm -1, PR arm -2) have the original marker and firewall rule",
          """$ for q in e2e-l1-bk5-1 e2e-l1-bk5-2; do qvm-start -q $q; qvm-run -p $q 'sha256sum /home/user/marker'; qvm-shutdown --wait $q; done
e2e-l1-bk5-1 880ee0ab1a6a70a0c14d3e7e50cc2447ec5fd67b4e0146fda546da9a4300be6c  /home/user/marker
e2e-l1-bk5-2 880ee0ab1a6a70a0c14d3e7e50cc2447ec5fd67b4e0146fda546da9a4300be6c  /home/user/marker
(original e2e-l1-bk5: 880ee0ab1a6a70a0c14d3e7e50cc2447ec5fd67b4e0146fda546da9a4300be6c, printed when the marker was written)
$ qvm-firewall e2e-l1-bk5-2 list
NO  ACTION  HOST          PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -             -         -        -               -          -       -
1   accept  192.0.2.1/32  -         -        -               -          -       -
"""]]
write("sc545", dict(dir="QubesOS__qubes-core-admin-client__545", logs=[RAW + "logs/run-c545.log"], readme=readme, tested=tested, build=build,
      extra_details=extra, files=[[RAW + "craft545.py", "raw/craft545.py"], [RAW + "logs/run-c545-badflag.log", "raw/run-c545-badflag.log"]]))
