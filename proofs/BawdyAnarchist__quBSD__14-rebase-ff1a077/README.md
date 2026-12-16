# quBSD #14 checked against upstream `main` (`ff1a077`)

Upstream fixed most of what `BawdyAnarchist/quBSD#13` and `#14` reported in its own commits on 12 Dec 2026 (`ac75170` to `ff1a077`). One bug from #14 is still on `main`: `xephyr-xclip` never clears its Ctrl/Shift state, so after one Ctrl press a plain `v` typed into a Xephyr nest releases the clipboard to that nest. The rebased #14 is that two-line fix, tested below on FreeBSD 14.5.

This run also found two more things:

- Head `86d7cc8` of #14 is broken in `exec.poststart`. FreeBSD's `chflags` refuses `-R` together with `-h`, so with that head no appjail gets its `schg` flags or its securelevel (log below). This is one more reason to drop those hunks.
- Upstream's new compat-name check in `exec.poststart` (`ff1a077`) still lets a rootjail make the host set `schg` on host directories. Root in the rootjail replaces `/compat` or `/usr/local` with an absolute symlink. When an appjail cloned from it starts, host-side `chflags -fR schg $R_MNT/compat/<name>/bin` (or `$R_MNT/usr/local/lib`) follows the symlink on the host. The only effect shown is that host files become immutable until host root clears the flag (the host was at securelevel -1). No code execution and no file read. The fix depends on a design choice, so it is left as a question for the maintainer and is not in the PR.

## Environment

FreeBSD 14.5-RELEASE-p5 amd64 (official BASIC-CLOUDINIT-zfs qcow2, SHA-256 checked) under KVM, KSM on the KVM host (no timing claims), host UUID `7805d91b-ecba-4780-97bd-f6fa48e7e52a`. FreeBSD clang 21.1.8, `xorg-vfbserver`/`xephyr` 21.1.26, `xclip` 0.13.99, `xdotool` 4.20260303.1, `bspwm` 0.9.12 (`clip-env.log`). quBSD trees: `main` = `ff1a077`, `fix` = `main` + `e818bf6`, `pr14` = `86d7cc8`. Cells were set up by hand as in the earlier B2F run (`setup-qubsd.sh`, plus `DEVFS_RULE="4"`, `/etc/devfs.rules` and `kern.racct.enable=1`).

## 1. xephyr-xclip paste gate (still on `main`; fixed by the rebased #14)

`clip-test.sh`: host display Xvfb `:0` with bspwm, two Xephyr nests `:11` and `:12`, and a fresh `xephyr-xclip` (both builds use `cc -DDEBUG -Wall -Wextra -Werror -std=c11`, no warnings). Each try copies `SECRET-from-nest-11` in `:11`, focuses the `:12` window, sends the listed host key events with `xdotool`, and then asks for CLIPBOARD from `:12` with `xclip -o`. Each case ran 3 times. All 3 runs gave the same result:

| Keys before the paste request | `main` `ff1a077` | with the fix |
|---|---|---|
| none | denied | denied |
| Ctrl+V | served | served |
| Shift+Insert | served | served |
| plain `v`, Ctrl never pressed | denied | denied |
| Ctrl pressed and released, then plain `v` | **served** | denied |
| Shift pressed and released, then plain `Insert` | **served** | denied |

Full output: `clip-main.log`, `clip-fix.log`. Patch: `0001-xephyr-xclip.patch`.

## 2. `chflags -R -h` in head `86d7cc8` of #14

`chflags-Rh.log`: `chflags: the -R and -h options may not be specified together.`, exit 1. With the `pr14` tree, the appjail started with no `schg` on `/bin` or `/etc` and with securelevel `-1` instead of `1` (`poststart-pr14.log`). With `main` the appjail has `schg` and securelevel `1` (`poststart-main.log`).

## 3. Host-side `chflags` follows rootjail symlinks (`main`, open question)

`poststart-test.sh main` (`poststart-main.log`):

```text
$ qb cmd -y -r 0base "rm -rf /compat /usr/local; ln -s /var/q14host/compatroot /compat; ln -s /var/q14host/native /usr/local; ls -l /compat /usr/local"
0base: created
lrwxr-xr-x  1 root wheel 23 Dec 12 16:10 /compat -> /var/q14host/compatroot
lrwxr-xr-x  1 root wheel 19 Dec 12 16:10 /usr/local -> /var/q14host/native
0base: removed
$ qb cmd -y -r work "sysctl -n security.jail.jailed"
work: created
1
== host dirs after:
drwxr-xr-x  2 root wheel schg,uarch 3 Dec 12 16:10 /var/q14host/compatroot/x/bin
drwxr-xr-x  2 root wheel schg,uarch 2 Dec 12 16:10 /var/q14host/compatroot/x/etc
drwxr-xr-x  2 root wheel schg,uarch 3 Dec 12 16:10 /var/q14host/native/lib
drwxr-xr-x  2 root wheel schg,uarch 2 Dec 12 16:10 /var/q14host/native/sbin
$ echo change >> /var/q14host/native/lib/hostfile   (as host root)
poststart-test.sh: cannot create /var/q14host/native/lib/hostfile: Operation not permitted
```

`/var/q14host` is a host directory that is not part of any jail. Before the appjail started, none of these entries had `schg`. The lab used a harmless host path. With `/compat -> /usr`, the same code would reach host `/usr/local/bin` and `/usr/local/etc` (that case was not run).

What was not tested: no real Xorg session or real jailed GUI app for test 1 (Xvfb and `xdotool` drive the same XI2 raw events). quBSD was set up by hand, not with the installer.

<!-- models: BawdyAnarchist/quBSD#13 -->
## Models used for each step of BawdyAnarchist/quBSD#13

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown |
| verification | Claude Opus 5.5 (TR-issues, QUBSD-14) |
| review | Claude Opus 5.5 (JQ10); priority re-judge Claude Opus 5.5 (PRIORITY-REJUDGE-20261215) |
| text | Claude Opus 5.5 (prose_writer.py, this lane) |
| prose council | GPT 6.3 Astra (openai/gpt-6.3-astra, actual gpt-6.3-astra): cut-only prose rounds 1 and 2 on this text; its cuts are in the final body, and its reader check passed in both rounds |
| fact sheet plan and edits after council | Claude Opus 5.5 (this lane): FACTS.md, PLAN.md, the restored facts after the cut rounds, the queue item and this hold fix |
| hold fix plan review | GPT 6.3 Astra: plan council rounds 1-3 on the hold fixes (COUNCIL/RESUBMIT-V3-ISSUES-other-1-holdfix); no change to this text came from it |
<!-- /models: BawdyAnarchist/quBSD#13 -->

<!-- models: BawdyAnarchist/quBSD#14 -->
## Models used for each step of BawdyAnarchist/quBSD#14

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (found in the 9-12 Dec expansion passes; no record names the session that found it: RESUBMIT-ATTRIB/attribution.json after DEEP-ATTRIB) |
| verification | Claude Opus 5.5 (lane QUBSD-14, 12 Dec: the FreeBSD 14.5 runs on the proof page); Claude Opus 5.5 (this lane, 16 Dec: the tested patch applied to ff1a077 gives the shipped file, blob b9da3c19) |
| code | Claude Opus 5.5 (this lane, 16 Dec: the two lines and the commit message written again on ff1a077, byte-identical to the tested file; writer gate pick while Fable 5.2 access is constrained; transcript /srv/lanes/RESUBMIT-V3-BawdyAnarchist-quBSD/out.jsonl on aws2) |
| tests | none added: the repository has no tests and no CI |
| review | Claude Opus 5.5: judge JQ10, 12 Dec, the rebased head 286891d (same tree), GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon: shape round of 15 Dec on tree 30ed3291 (lane RESUBMIT-CODE-BawdyAnarchist-quBSD), ship, GPT 6.3 Astra: plan round, 16 Dec (blocking, 5 points answered), GPT 6.3 Astra: shape round, 16 Dec, VERDICT ship, tree 30ed3291, GPT 6.3 Astra: prose rounds 1 and 2, 16 Dec (cuts and reader; round 2 clean) |
| text | Claude Opus 5.5 (prose_writer.py, clean context), cut-only edits by GPT 6.3 Astra, one restored phrase and the disclosure sentence by Claude Opus 5.5 (this lane) |
| kind judgement | Claude Opus 5.5 (judge JQ10, 12 Dec: sec:low, changed from the proposed bug:low); Claude Opus 5.5 (PRIORITY-REJUDGE-20261215 of #13: the same tag) |
<!-- /models: BawdyAnarchist/quBSD#14 -->
