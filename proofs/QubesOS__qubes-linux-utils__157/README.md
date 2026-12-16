# Proof for qubes-linux-utils#157: the refused link is named, not its target

Pull request: https://github.com/QubesOS/qubes-linux-utils/pull/157, which fixes
https://github.com/QubesOS/qubes-issues/issues/10936.

When a receiving qube refuses a symbolic link in a file copy, the error should name that link. With the official
package it names the file the link points to. This page shows one qube going through three package states: official,
with the PR commit, and with that commit reverted. Only the build with the commit names the link. The copy is refused
in all three, with the same exit status, and an allowed link still copies.

## What was tested

The PR has one commit, `3f04e1ca`, on top of main `3272160`. Its tree is `cd173011`. It changes one argument in
`qrexec-lib/unpack.c`: when the receiver refuses a link, it now reports the path of the link instead of its target.
The file has the same blob (`d4ec1924`) in v4.3.19, in v4.3.20 and on main. So a 4.3.19 build tests the same code.

The same test ran earlier on Qubes OS inside a virtual machine. That record is in
[`../QubesOS__qubes-issues__10936/`](../QubesOS__qubes-issues__10936/). This run repeats it on real hardware and
adds the reverted build.

## Setup

- Host: bare-metal Qubes OS 4.3.2. The first line of the log records the boot and the host state. In dom0:
  `qubes-core-dom0-linux-4.3.26-1.fc41` and `qubes-utils-libs-4.3.19-1.fc41`.
- Receiving qube: a throwaway AppVM based on `fedora-44-xfce`, with no net qube.
- Packages: two test builds of 4.3.19 from the repository's RPM spec in a Fedora 44 container. The `luw2fix157`
  build adds the commit to `v4.3.19`. The `luw2rev157` build reverts it again, so its tree is the same as
  `v4.3.19`. Sources and SHA-256 sums are in [`build/builds.txt`](build/builds.txt), and the build script is
  [`scripts/build157.sh`](scripts/build157.sh).
- Sequence: the qube starts with the official package. Then `rpm -Uvh` installs the fixed build, and later the
  reverted one. The script is [`scripts/t157.sh`](scripts/t157.sh). Each state receives the same three trees from dom0 with
  `qvm-copy-to-vm`. The log line for each state shows the installed package and the first 16 hex digits of the
  SHA-256 of `libqubes-rpc-filecopy.so.2`.

The three trees:

| Tree | Content | Expected |
|---|---|---|
| `user` | the case from the report: `user/Desktop/Terminal.desktop` is an absolute link to a regular file in the same copy | refused |
| `bad` | `bad/sub/link` points to a target with the control character 0x01 | refused |
| `ok` | `ok/link` is a relative link to `sub/f.txt` inside the copy | copied |

## Result

| Receiving qube | `user` | `bad` | `ok` |
|---|---|---|---|
| official 4.3.19 | names the target `/root/test/t157/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop`, exit 67 | "Name might look somewhat like" `x_y`, exit 84 | exit 0, link copied |
| with the commit | names the link `user/Desktop/Terminal.desktop`, exit 67 | "Name might look somewhat like" `bad/sub/link`, exit 84 | exit 0, link copied |
| commit reverted | same as official, exit 67 | same as official, exit 84 | exit 0, link copied |

The decisive lines, copied from [`logs/runs.log`](logs/runs.log):

```text
stock user: Cannot verify that link at "/root/test/t157/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop" would not be broken by copy
stock user: exit status: 67
fixed user: Cannot verify that link at "user/Desktop/Terminal.desktop" would not be broken by copy
fixed user: exit status: 67
reverted user: Cannot verify that link at "/root/test/t157/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop" would not be broken by copy
reverted user: exit status: 67
```

In every state the regular file behind the absolute link arrived before the copy stopped, as the reporter saw. Which
entries arrive first depends on the order in which the sender walks the tree. The `arrived:` lines in the log list
what each copy left in `~/QubesIncoming/dom0`. [`traces.md`](traces.md) has the same log split into one fold per
package state.

## Repository tests

On 16 Dec 2026 the commands of the repository's CI test job ran locally on main `3272160` and on `3f04e1ca`. Three
of them exited 0 on both: the imgconverter unit tests (14, OK), `make -C qrexec-lib check NO_REBUILD_TABLE=1` with
the CI coverage flags, and `gptfixer/test.sh`. None of these tests reaches the changed line, because `make check` covers only
the validators. The log is [`unit/ci-per-commit.log`](unit/ci-per-commit.log).

In that log, the step `make -C qrexec-lib (all, -Werror)` exited 2 on both trees. It reused the objects that the
check step had built for coverage, but linked them without `LDFLAGS=--coverage`. So the `__gcov_*` symbols were
missing. After `git clean -fdx`, a plain `make -C qrexec-lib` built both trees without warnings. The two clean
builds are at the end of the log.

## Not covered

- A Debian receiver. It builds the same `unpack.c`, but no Debian qube ran here.
- A link refused for its own name, or a link at the top of the copy. The validator
  `qubes_pure_validate_symbolic_link_v2()` checks the name and the target together, and every refusal goes through
  the changed `do_exit()` call. That comes from reading the code. Neither case ran.

The script calls the receiving qube `test-x1`. On 16 Dec no qube with that name exists on the host.

Written with AI assistance: an AI agent ran the builds and the tests and wrote this page from their logs.

<!-- models: QubesOS/qubes-linux-utils#157 -->
## Models used for each step of QubesOS/qubes-linux-utils#157

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | none: reported by a person (unman) in QubesOS/qubes-issues#10936 (RESUBMIT-ATTRIB/attribution.json) |
| verification | Claude Opus 5.5 (lane IF2, 13 Dec: nested-lab before/after and regression runs, attribution.json); Claude Opus 5.5 (lane RESUBMIT-CODE-linux-utils-w2, 15 Dec: bare-metal official, fixed and reverted runs, by its notes, transcript not on aws2); Claude Opus 5.5 (this lane, 16 Dec: CI test commands on main and on the commit, transcript /srv/lanes/RESUBMIT-V3-linux-utils-2/out.jsonl on aws2) |
| code | Claude Opus 5.5 (lane IF2, 13 Dec, attribution.json); re-derived in this lane by Claude Opus 5.5 on a fresh branch from main, giving the identical tree cd173011 (DECISION.md) |
| review | unknown: pre-posting review by judge JQ-IF2 (attribution.json, no session record), GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon: earlier rework council rounds 1-3, 15 Dec (shape: ship), GPT 6.3 Astra: this lane's plan round 1 (1 blocking point, answered), Gemini 4 Neon: this lane's shape round 2 (ship, tree cd173011); GPT 6.3 Astra failed in that round, not counted, GPT 6.3 Astra: this lane's prose round (cut and reader) |
| text | Claude Opus 5.5 (prose_writer.py draft, WRITER-OUT model=claude-opus-5-5); GPT 6.3 Astra (cut round); Claude Opus 5.5 (this lane: fold split, Fixes line, disclosure sentence, one restored fold summary) |
| kind judgement | Claude Opus 5.5 (this lane: bug:low kept), GPT 6.3 Astra agreed in plan round 1 |
<!-- /models: QubesOS/qubes-linux-utils#157 -->
