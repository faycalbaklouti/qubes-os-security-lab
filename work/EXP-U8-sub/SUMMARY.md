# EXP-U8-sub: submission judge for EXP-U8 / EXP-U8-ver (12 Dec)

## Submitted

| Item | Where | Tag | Evidence | Proof |
|---|---|---|---|---|
| EXP-U8-01 mirage-net-xen ring handling | https://github.com/mirage/mirage-net-xen/issues/128 | `[bug:mid]` | own harness rerun (stock / with shared-memory-ring#46 / patched) | tracker `6a64364` proofs/mirage__mirage-net-xen__ring-and-ndpv6 |
| EXP-U8-02 mirage-tcpip Ndpv6 exceptions | https://github.com/mirage/mirage-tcpip/issues/545 | `[bug:low]` | own clean ndpv6-only reproducer on main 6147c0c | same folder |
| EXP-U8-07 sdwdate persisted floor | https://github.com/Kicksecure/sdwdate/issues/60 | `[bug:low]` | own harness rerun on main 8bc75a5 + own read-only live sys-whonix check | tracker `8b2f0ad` proofs/Kicksecure__sdwdate__persisted-fast-grace |
| EXP-U8-04 import exit code | signed commit `553dbb362dc94ef022c9aefdc61b8afabb26e695` fast-forwarded onto QubesOS/qubes-core-admin-client#545, body edited once | (PR keeps `[bug:mid]`) | own live nested-lab run (rpm 4.3.36 / main / #545 / #545+commit), CI-image unit tests + pylint | tracker `aa0b025` proofs/QubesOS__qubes-core-admin-client__545-truncated-chunks |

Mirage issues are issue-first (rule 7e); no PRs. Nothing posted on shared-memory-ring#46 (the new issue references it).

## Judge decisions that differ from the lane brief

- **Kinds downgraded from `sec` to `bug`.** None of the three non-Qubes findings has a demonstrated security impact: harness only, no unikernel crash or real attack run. mirage-tcpip: mirage-net-xen 2.1.9 catches the callback exception, so it is low there.
- **EXP-U8-03 held (no qubes-issues ticket, no PR).** The symlink overwrite needs an archive encrypted with the restore passphrase (`test_f03.py` encrypts `vm1/pwn.000.enc` with it). The `qvm-backup-restore` man page on `main` says backups made by someone who knows the passphrase are not protected and must use `--paranoid-mode`, so filing it as `[sec:mid]` contradicts documented design (the #11367 / #11365 pattern). The passphrase-free part (FIFO `backup-header` hang) only affects archives stored in dom0, only hangs the command, and is the same class as qubes-issues#11401 (pre-auth header DoS, P: minor, fixed by #545 for scrypt). Not worth a new ticket; could be offered on #545/#11401 if maintainers engage. The 60-line patch (tar `-k`, helpers) was not maintainer-view minimal either.
- **EXP-U8-04 incremental rewritten.** The EXP-U8-ver incremental had an 86-character line (pylint `max-line-length=80`, CI fail), an unused `elif` branch (`cleanup_tar2` is always called with `wait=True`) and an unexplained `if not terminate` behaviour change. Pushed a 5-line version instead.

## Evidence integrity problem in EXP-U8-ver (do not reuse its live log)

`EXP-U8-ver/logs/f03_f04_live_dom0.log` does not match the raw output of the run it summarises (raw output kept in the orchestrator's shell output files, `sh_26b0a15ae001...out` and `sh_26b0bc373001...out`):

- raw: `RPM: qubes-core-admin-client-4.3.36-1.u2vcli.fc41.noarch` (another lane's test build was installed); published: `4.3.36-1.fc41`.
- raw first run: `[EXP-U8-04 PR545_PLUS_F04] T2_regression_full_2chunk: rc=1 restored_ok=False`, then the script crashed; the published log shows only the passing rerun, whose dom0-home was `10.0 KiB` (not two chunks).
- raw: `[PATCHED_F03] HONEST FULL RESTORE RC=0 restored_vm_exists=False`; published: `(created u8v-bk-src-1, cleaned up)`.
- the live script (`/tmp/live_e2e_03_04.py` in dom0) was not kept.

None of it was published. Every result submitted here comes from reruns in this lane.

## Skipped per brief

EXP-U8-05 (split-browser, needs a live Firefox check), EXP-U8-06 (dist-upgrade, tracker-only).

## Files here

issue texts (`issue-*.md`), PR body before/after, scripts (`e2e04.sh`, `netif-run.sh`, `ndpv6-run.sh`, `ut_inner*.sh`), and `proof/` (the published folders).
