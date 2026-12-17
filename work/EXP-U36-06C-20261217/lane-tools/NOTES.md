# EXP-U36-06C-20261217 notes (working file, newest last)

skills loaded: qubes-description-quality, clear-human-communication 2026-12-17T22:12Z (no code for a repository in this lane, so qubes-code-quality isn't needed; the README and SUMMARY follow the description skill)
model: anthropic/claude-opus-5-5 (this session)

- 22:10 the R4.4 lab of R44-LAB-EXP-U36-20261217 is gone (/srv/e2e/u36v deleted at 17:09Z). aws3 and aws4: ssh timed out.
  /srv/e2e/p855/vm/p855.qcow2 (PERF-855-BEN, stopped 18:28Z with stock packages, rpm -V only `.M /var/run/qubes`) is
  the read-only backing file of PERF-QUBESD-STARTUP's running overlay (note /srv/e2e/p855/IN-USE-AS-BACKING-FILE.txt).
  I don't boot p855 itself; I boot my own qcow2 overlay on it the same way (/srv/e2e/u36c/vm/u36c.qcow2), so p855.qcow2
  is never written. Note left: /srv/e2e/p855/IN-USE-AS-BACKING-FILE-u36c.txt.
- 22:13:54 capacity: "CAPACITY OK host=<cloud-host> private_labs=2/5 load=2.26/24 mem_avail=78G need=18G"
  (tracker ops/tools/lab-capacity.sh; /srv/e2e/scripts/lab-capacity.sh doesn't exist on aws). Host KSM run=0, host
  boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88 (same host and boot as run B). QEMU mem-merge=off, 8 vCPU, 16 GiB.
- 22:15 dom0 up after 79 s (LUKS passphrase over QMP). dom0 boot_id de060b30-a525-4d8e-9639-e53b8917cf77, KSM 0.
- 22:16:46 V.sh (V-C-u36c.log): the same dom0 versions as run B (qubes-core-dom0 4.4.1-1.99, qrexec 4.4.2-1.23,
  python3-qubesadmin 4.4.3-1.68, xen-hypervisor 4.22.0-1.18, kernel 6.18.68-1.qubes.34); rpm -V baseline the same single
  `.M /var/run/qubes` line. The image has no Whonix qubes and four halted leftover qubes e2e-p855-f1..f4; item 06 uses
  neither. Kit copied unchanged (sha256sum -c: 30 OK), plus one new step file steps/06-C.sh (sha256 4ebb7fc0...).
- Why 06-C differs from 06-B3: in 06-B3 the single-sender control (06-3b) started 19 s after the paired run started,
  and journald's default RateLimitIntervalSec is 30 s; both senders' entries carry the same unit
  (`_SYSTEMD_UNIT=session-3.scope`), which is journald's rate-limit key. 06-C keeps the default settings for every
  counted run, as the decision rule asks, and waits 40 s idle before each run so each starts in a fresh window. Order:
  C-1 control (second sender alone), C-2 the paired run (the 06 (c) question), C-3 control again, then the journald lines
  about suppressed messages since C-2, C-4 the paired run with rate limiting off (drop-in in /run, removed after), C-5
  cleanup of the three qubes and the policy file.
- 22:17:04 06-C started (log 06-C-u36c.log in dom0 /root/e2e/EXP-U36-VER-GPT2).
- 22:18:52-22:22:42 06-C: C-1 control 150/150; C-2 paired 0/150 (first sender 35,000/200,000, 151 OK); C-3 control 150/150 with `Suppressed 165150 messages from session-2.scope` at 22:21:27; C-4 rate limiting off 150/150 and 200,000/200,000. 22:22:43 cleanup.sh clean (no e2e-u36v qube or policy, rpm -V the baseline line, qubesd active).
- 22:23:28 dom0 poweroff (com1: Entering ACPI S5 state), QEMU gone; 22:24:27 /srv/e2e/u36c and my backing-file note removed.
- 22:23:56-22:24:20 verdict session try1, openai/gpt-6.3-astra only, rc=0: PRESENT, depends on journald's rate limiting.
- 22:25-22:35 proof folder (24 files), README by Claude Opus 5.5: style-check 0 FAIL 1 WARN, render_md 0/0, renders looked at, verify_readme 4 excerpt lines and 13 links OK, check-ignore nothing ignored.
