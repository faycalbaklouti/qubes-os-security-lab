# quBSD#14 on upstream `main` `ff1a077`: the paste-gate fix, tested on FreeBSD 14.5

On upstream quBSD, the clipboard broker for Xephyr nests never clears its Ctrl and Shift state after a key release. So after one Ctrl press, a plain `v` typed into a nest releases the clipboard to that nest, as Ctrl+V would. The rebased pull request is a two-line fix. With it, the plain `v` was denied in all three runs, and Ctrl+V and Shift+Insert still pasted.

The test ran on FreeBSD 14.5 in a VM under KVM, against `main` at `ff1a077` with and without the fix. The full output is in [`clip-main.log`](clip-main.log) and [`clip-fix.log`](clip-fix.log).

Pull request: [BawdyAnarchist/quBSD#14](https://github.com/BawdyAnarchist/quBSD/pull/14), open on 18 December 2026. Its head `33d8fc0d` changes the same two lines as the tested patch, [`0001-xephyr-xclip.patch`](0001-xephyr-xclip.patch).

Upstream fixed most of what [BawdyAnarchist/quBSD#13](https://github.com/BawdyAnarchist/quBSD/issues/13) and the earlier version of #14 reported, in its own commits on 12 December 2026 (`ac75170` to `ff1a077`). The audit's [comment on quBSD#13](https://github.com/BawdyAnarchist/quBSD/issues/13#issuecomment-7655564174) lists what each commit fixed. The same run found two more problems, described in sections 2 and 3.

## 1. Paste gate: still open on `main`, closed by the fix

The test script [`clip-test.sh`](clip-test.sh) uses Xvfb with bspwm as the host display `:0` and two Xephyr nests, `:11` and `:12`. The script starts a fresh `xephyr-xclip` for each build. Both builds were compiled with `cc -DDEBUG -Wall -Wextra -Werror -std=c11`, without warnings.

Each try does four things:

1. Copy `SECRET-from-nest-11` in `:11`.
2. Focus the `:12` window.
3. Send the host key events of the row with `xdotool`.
4. Ask for CLIPBOARD from `:12` with `xclip -o`.

Each case gave the same result in three runs:

| Keys before the paste request | `main` `ff1a077` | with the fix |
|---|---|---|
| none | denied | denied |
| Ctrl+V | served | served |
| Shift+Insert | served | served |
| plain `v`, Ctrl never pressed | denied | denied |
| Ctrl pressed and released, then plain `v` | **served** | denied |
| Shift pressed and released, then plain `Insert` | **served** | denied |

The two rows that differ, from the first run in [`clip-main.log`](clip-main.log):

```text
[main] Ctrl pressed+released, then plain v: PASTE_SERVED
[main] Shift pressed+released, then Insert: PASTE_SERVED
```

The same rows with the fix, from [`clip-fix.log`](clip-fix.log):

```text
[fix] Ctrl pressed+released, then plain v: denied (xclip: Error: window id 0x200001 cannot convert CLIPBOARD selection to target 'STRING')
[fix] Shift pressed+released, then Insert: denied (xclip: Error: window id 0x200001 cannot convert CLIPBOARD selection to target 'STRING')
```

## 2. Earlier head `86d7cc8`: `chflags -R -h` broke `exec.poststart`

The first version of #14 was head `86d7cc8`. It called `chflags -fRh` in `exec.poststart`, a combination that FreeBSD refuses. [`chflags-Rh.log`](chflags-Rh.log) shows the error, `chflags: the -R and -h options may not be specified together.`, and exit 1.

With the tree of that head, the tested appjail ran at securelevel -1 instead of 1. The appjail had no immutable flag on its `/bin` and `/etc`. These lines are from [`poststart-pr14.log`](poststart-pr14.log):

```text
chflags: the -R and -h options may not be specified together.
1
  Failed command:
    # chflags -fRh schg -- '/qubsd/work/bin'
== jls:
name path securelevel
work /qubsd/work -1
== appjail's own dirs (flagged as intended?):
drwxr-xr-x   2 root wheel uarch  49 Sep  4 09:57 /qubsd/work/bin
lrwxr-xr-x   1 root wheel uarch  23 Dec 12 16:16 /qubsd/work/compat -> /var/q14host/compatroot
drwxr-xr-x  30 root wheel uarch 106 Dec 12 16:18 /qubsd/work/etc
```

With `main`, the same appjail had the flag on both directories and securelevel 1, as [`poststart-main.log`](poststart-main.log) shows. The rebased pull request no longer changes `exec.poststart`.

## 3. `main`: host-side `chflags` follows symlinks of a rootjail (open question)

Upstream added a check of compat names to `exec.poststart` in `ff1a077`. Root in a rootjail can still make the host set the immutable flag `schg` on host directories. Root in the rootjail replaces `/compat` or `/usr/local` with an absolute symlink. When an appjail cloned from it starts, the host runs `chflags -fR schg $R_MNT/compat/<name>/bin`, or the same on `$R_MNT/usr/local/lib`. The symlink takes that call to the host directory.

This run is `poststart-test.sh main`, from [`poststart-main.log`](poststart-main.log):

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

`/var/q14host` is a host directory that is not part of any jail, and none of its entries had `schg` before the appjail started. The only effect shown is that host files become immutable until host root clears the flag, on a host at securelevel -1. No code execution or file read was shown. With `/compat -> /usr`, the same code would reach host directories under `/usr/local`. That case, which covers `/usr/local/bin` and `/usr/local/etc`, was not run.

The fix depends on a design choice, so it is not in the pull request. The audit asked the maintainer which direction to take, in the same [comment on quBSD#13](https://github.com/BawdyAnarchist/quBSD/issues/13#issuecomment-7655564174).

## Environment

FreeBSD 14.5-RELEASE-p5 amd64 ran as a VM under KVM, from the official BASIC-CLOUDINIT-zfs qcow2 with its SHA-256 checked. The host UUID is `7805d91b-ecba-4780-97bd-f6fa48e7e52a`. KSM was on in the KVM host, and this page makes no timing claim.

| Package | Version |
|---|---|
| FreeBSD clang | 21.1.8 |
| `xorg-vfbserver` and `xephyr` | 21.1.26 |
| `xclip` | 0.13.99 |
| `xdotool` | 4.20260303.1 |
| `bspwm` | 0.9.12 |

The versions are in [`clip-env.log`](clip-env.log). The three quBSD trees:

| Tree | Commit |
|---|---|
| `main` | `ff1a077` |
| `fix` | `main` plus `e818bf6`, the tested patch |
| `pr14` | `86d7cc8`, an earlier head of #14 |

quBSD was set up by hand with [`setup-qubsd.sh`](setup-qubsd.sh), not with the installer. The run also set `DEVFS_RULE="4"` and `kern.racct.enable=1`, and it wrote `/etc/devfs.rules`.

## Not covered

- A real Xorg session or a real jailed GUI app in section 1. Xvfb and `xdotool` drive the same XI2 raw events.
- The installer, because quBSD was set up by hand.
- The case `/compat -> /usr` in section 3.

## Files

- [`clip-test.sh`](clip-test.sh): the test of section 1.
- [`clip-main.log`](clip-main.log) and [`clip-fix.log`](clip-fix.log): its output without and with the fix.
- [`clip-env.log`](clip-env.log): date, host UUID and package versions.
- [`0001-xephyr-xclip.patch`](0001-xephyr-xclip.patch): the tested fix, commit `e818bf6`.
- [`rh.sh`](rh.sh): the check of the two options together, for section 2.
- [`chflags-Rh.log`](chflags-Rh.log): its output.
- [`poststart-test.sh`](poststart-test.sh): the test of sections 2 and 3.
- [`poststart-pr14.log`](poststart-pr14.log): its output for the earlier head.
- [`poststart-main.log`](poststart-main.log): its output for `main`.
- [`setup-vm.sh`](setup-vm.sh) and [`setup-vm.log`](setup-vm.log): the setup of the VM.
- [`setup-qubsd.sh`](setup-qubsd.sh) and [`setup-qubsd.log`](setup-qubsd.log): the setup of quBSD.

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

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
