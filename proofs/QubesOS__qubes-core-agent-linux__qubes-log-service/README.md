# qubes.Log: lines of two senders can mix in the log file, and every line gets "OK" when the disk is full

Qubes OS 4.4 adds a service that lets qubes send log lines to a log qube. With its file back end and two senders at once, a line from one sender can end up inside a line from the other. When the disk is full, the service still answers "OK" for every line while nothing reaches the file. The service is `qubes.Log`, and nothing uses it by default: no shipped policy allows it, and no sender or log-qube setup is shipped yet.

The tests showed no security impact. Only qubes that an administrator allows by policy can send. In the second run, no line in the file started with a false sender name, and a full disk only loses lines inside the log qube.

## Result

| Behaviour | First run | Second run |
|---|---|---|
| File back end, two senders at once: a line inside another sender's line | 40 of the second sender's 150 lines, while the first sent 16,994 lines of about 4,000 bytes | 1 of the second sender's 400 lines, while the first sent 6,000; no line started with the wrong sender's name |
| File back end, full disk: "OK" replies while the file stays empty | yes, and the journal had none of the lines either | yes |
| Journal back end: lines of a second sender lost while another sender floods | 39 of 150 lost; journald reported "Suppressed 68169 messages from session-1.scope" | not reproduced: all 200 kept while another sender sent 40,000 |
| Journal back end: a line with priority `<0>` shown on the log qube's terminals | yes, in a pseudo-terminal opened in the log qube | not checked on a terminal; the line was stored with priority 0, and journald's `ForwardToWall` default is on |

Only the two file-back-end results were reproduced and count as findings. The journal observations come from the first run alone.

## The decisive lines

The second run's mixed line, from part B of [the follow-up log][followup] (lines 60-64):

```text
file:// concurrent: ver-a OKs=6001 err='' | ver-b OKs=401 err=''
[...]
  OUT: total=6400 verb_clean=399 verb_midline=1 col0_forged=0 unprefixed=1
  OUT: SAMPLE verb_midline: 'ver-a <6> <6>AAAAAAAAAAAAAAAAAAAAAAAAAAA ... BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBver-b <6> <6>REAL_VERB_SEQ_0341\n'
```

The check joined the mixed line's start and end with ` ... `.

The full disk, from [the second run](logs/verification/f06.log) (lines 61-71). Two lines were sent to a file on a full 1 MiB tmpfs, and the sender got three "OK" replies, one when the service started and one per line:

```text
  OUT: tmpfs            1048576 1048576         0 100% /tmp/fullfs
$ qvm-features ver-logvm vm-config.log-backend 'file:///tmp/fullfs/drop.log'  [rc=0]
[...]
  OUT: OK
  OUT: OK
  OUT: OK
$ qvm-run -p ver-logvm 'ls -la /tmp/fullfs/drop.log; journalctl -n 20 --no-pager | grep ENOSPC-CHECK || echo ZERO_JOURNAL_HITS'  [rc=0]
  OUT: -rw-r--r--. 1 user user 0 Dec 14 20:16 /tmp/fullfs/drop.log
```

In the first concurrent check of [f06.log][f06], the second sender's script failed (lines 37-55). In the first journal check, the second sender sent no lines (line 89). The follow-up log repeats both. In the first run, the mixed lines are in section 2 of [l3c_log_rest.py.log](logs/first-run/l3c_log_rest.py.log), and the full disk in section 3. The journal losses are in section A of [l2_log_flood.py.log](logs/first-run/l2_log_flood.py.log), and the terminal message in [l1_log_identity.py.log](logs/first-run/l1_log_identity.py.log) (line 35).

## Cause

This is a reading of the source on `main` [573c5c05][main]. The file back end opens the file for appending and turns off stdio buffering ([vm-log.c, lines 117-136][open]). The log qube lacked `strace`, so the writes weren't traced and the split remains unexplained. The service writes each line with `fprintf` and doesn't check the result ([lines 164-170][write]). It then answers "OK" after every line ([lines 289-293][ok]).

## Checks that passed

| Check | Result | Record |
|---|---|---|
| Default policy | no policy allows `qubes.Log`: refused for every pair tried in the first run, and refused in the second | first run [l0_probe.py.log][l0]; second run [f06.log][f06], lines 13-23 |
| Sender name | taken from qrexec, not from the line: a line that starts with another qube's name was stored under the real sender | [l1_log_identity.py.log][l1], line 55; journald fields in [l3_log_edge.py.log][l3], line 11 |
| A qube without an allow rule | refused | [l1_log_identity.py.log][l1], line 37 |
| Log qube halted, policy with autostart | the log qube started and stored the line | [l3b_log_enospc.py.log][l3b], section 1 |
| Log qube halted, `autostart=no` | refused, and the log qube stayed halted | [l3c_log_rest.py.log][l3c], section 5 |
| Log qube killed mid-stream | the sender's call ended with "vchan connection closed early", exit code 255 | [l3c_log_rest.py.log][l3c], section 4 |
| Input handling in a sanitizer build | 3,986 runs and 33,631 output lines with no ASan or UBSan report. Unset and 9 invalid sender names were refused, a line with every byte value gave only printable output, and lines over 4,096 bytes were cut and marked with `...` | [harness-output.txt][harness] |

The sanitizer build compiled `qubes-rpc/vm-log.c` from `main` at 573c5c05, byte for byte, with QubesDB and syslog replaced by stubs, on an Ubuntu analysis host. Only the output is included, not the harness.

## Other observations

- A relative path such as `file://relative.log` writes to the log qube's home directory, in both runs. The path comes from dom0, through the `vm-config.log-backend` feature.
- In the first run, one sender filled 603 MB of the file in 25 seconds (section B of [l2_log_flood.py.log](logs/first-run/l2_log_flood.py.log)). The service has no size limit or rotation. Neither run counts this as a bug in itself.

## What ran where

Qubes OS 4.4.1 (development) ran in a KVM virtual machine, installed from the 14 December 2026 development image. The log qube and the senders were Fedora 44 qubes with `qubes-core-agent` 4.4.2-1.42 and `qubes-utils-libs` 4.4.0-1.20. The service binary has the same sha256 in both runs, `34af42e69741c614ae7cd2034fb42b96fa794e09a7822f7cecadc7a1fd6ea26b`. The second run's logs omit the dom0 policies allowing `qubes.Log` for the test qubes. The follow-up log shows one removed (line 72). The first run prints its policies. KSM was on in the host and off in dom0. The flooding rows depend on load and timing, and neither run measured a rate. The [lab record][lab] has the dom0 versions.

## How to reproduce

In dom0, allow the service for two test sender qubes and a test log qube in a policy file, for example `/etc/qubes/policy.d/30-test-log.policy`:

```text
qubes.Log * sender-a logvm allow
qubes.Log * sender-b logvm allow
qubes.Log * @anyvm @anyvm deny
```

For the mixed lines, select the file back end with `qvm-features logvm vm-config.log-backend file:///home/user/test.log`. Then pipe lines into `qrexec-client-vm logvm qubes.Log` from both senders at the same time, and look for a line in `/home/user/test.log` that holds both senders' text. These steps follow both runs but weren't run as written, because the runs' scripts sent the lines.

For the full disk, these are the second run's dom0 commands, lines 62-70 of [its log][f06]. Its log qube was `ver-logvm`, and `ver-s2` was an allowed sender.

```sh
qvm-run -u root -p ver-logvm 'mkdir -p /tmp/fullfs && mount -t tmpfs -o size=1m tmpfs /tmp/fullfs && chmod 777 /tmp/fullfs && dd if=/dev/zero of=/tmp/fullfs/fill bs=4096 2>/dev/null || true; df -B1 /tmp/fullfs'
qvm-features ver-logvm vm-config.log-backend 'file:///tmp/fullfs/drop.log'
qvm-run -p ver-s2 'printf "<6>ENOSPC-CHECK-1\n<6>ENOSPC-CHECK-2\n" | qrexec-client-vm ver-logvm qubes.Log'
qvm-run -p ver-logvm 'ls -la /tmp/fullfs/drop.log; journalctl -n 20 --no-pager | grep ENOSPC-CHECK || echo ZERO_JOURNAL_HITS'
```

Remove the policy file afterwards.

## Not covered

- A rate for the mixed lines: the two runs used different loads.
- The journal losses under the second run's own load, and the terminal message in the second run.
- A sender daemon or a log-qube setup.
- Real hardware.
- A fix.

## Files

- [logs/verification/f06.log](logs/verification/f06.log): the second run. The follow-up checks are in part B of [followup.log][followup], in the vm-config proof folder.
- [logs/first-run/](logs/first-run/): the first run. `l3_log_edge.py.log` and `l3b_log_enospc.py.log` also hold the first run's case of [the stale "Running" state][stale].
- [logs/sanitizer/harness-output.txt](logs/sanitizer/harness-output.txt): the sanitizer run.
- [logs/first-run/src-grep-qubes-log.txt](logs/first-run/src-grep-qubes-log.txt): a search of 204 QubesOS repositories for code that uses the service.

The logs shorten test qube, feature and file names and omit private host names and paths. No other edits were made. The scripts aren't included. The logs show commands, return codes and output. Steps performed directly by the scripts show only a result or nothing. Lines starting with `$` ran in dom0, and `IN <qube> $` lines ran inside that qube.

[l0]: logs/first-run/l0_probe.py.log
[l1]: logs/first-run/l1_log_identity.py.log
[l3]: logs/first-run/l3_log_edge.py.log
[l3b]: logs/first-run/l3b_log_enospc.py.log
[l3c]: logs/first-run/l3c_log_rest.py.log
[f06]: logs/verification/f06.log
[harness]: logs/sanitizer/harness-output.txt
[main]: https://github.com/QubesOS/qubes-core-agent-linux/tree/573c5c057134b6966c2d507e671d7f55dfbd5e1b
[open]: https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/qubes-rpc/vm-log.c#L117-L136
[write]: https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/qubes-rpc/vm-log.c#L164-L170
[ok]: https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/qubes-rpc/vm-log.c#L289-L293
[followup]: ../QubesOS__qubes-core-admin__vm-config-large-value-failed-start/logs/verification/followup.log
[stale]: ../QubesOS__qubes-core-admin__shutdown-timeout-stale-running-state/README.md
[lab]: ../QubesOS__qubes-core-admin__r4.4-live-checks-2026-12-14/README.md

Nothing on this page was checked by hand.

Models used: the service, identity, journal and flood tests and the first sanitizer build by Claude Fable 5.2, the sanitizer fix, its 3,986 runs and the journald fields by Gemini 4 Neon, the mixed-line, full-disk and log-qube-down tests by Gemini 4 Carbon, the second run by Gemini 4 Neon and Gemini 4 Carbon, its review by GPT 6.3 Astra, the source check, log clean-up and this page by Claude Opus 5.5, the review of the plan for these pages by GPT 6.3 Astra, and the review of this page by Gemini 4 Neon and GPT 6.3 Astra.

Written with AI assistance.
