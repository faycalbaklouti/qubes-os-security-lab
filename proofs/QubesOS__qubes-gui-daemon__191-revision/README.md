# qubes-gui-daemon#191, revision of 16 Dec 2026: `-p` cardinal values in qubes-guid

PR: https://github.com/QubesOS/qubes-gui-daemon/pull/191. The revision is one commit on `main` 4d8c2519 that changes one line in `gui-daemon/xside.c`. Its tree is `4e9650aa4770fa462ebe3ca1119480165ae83de9`.

`qubes-guid -p NAME=c:v1,v2,...` sets a CARDINAL property on the qube's windows. `parse_cmdline_prop()` stores the values as `long` (8 bytes on x86_64) but allocated 4 bytes per value, so it wrote past the end of the allocation. With a list of 1000 values, qubes-guid on `main` aborts in `malloc()` before any window of the qube appears. With the revision it sets all 1000 values.

## Result

| Case | `main` 4d8c2519 | revision | `main` again |
|---|---|---|---|
| 1000 values (`c:1,2,...,1000`) | `Fatal glibc error: malloc.c:2599 (sysmalloc): assertion failed`, exit 134, no window | window shown, `_RV3_CARD(CARDINAL)` has 1000 values | as on `main` |
| 3 values (`c:7,8,9`) | window shown, `_RV3_CARD(CARDINAL) = 7, 8, 9` | the same | the same |
| empty item (`c:1,,2`) | `parse_cmdline_prop: Assertion 'i == nelements' failed.`, exit 134 | the same (unchanged by this PR) | the same |

With the revision, a normal start through `qvm-start-daemon`, without `-p`, shows the qube's window.

The 3-value case writes past the allocation on `main` too, but small overruns don't always make glibc abort; this run didn't see one.

## How it was run

1. RPMs were built from `rpm_spec/gui-daemon.spec.in` in a Fedora 41 container with the Qubes R4.3 build dependencies (`qubes-gui-common-devel` 4.4.0), with the Makefile's `-Werror` and 0 compiler warnings ([`kit/rpmb.sh`](kit/rpmb.sh)). The revision's RPMs came from commit `3ecc65fb`, which has the same tree as the PR's commit; only the commit message changed after the build.
2. [`kit/t191v3.sh`](kit/t191v3.sh) ran as root in dom0 under the host's package lock. It installed each build over the stock 4.3.20 set with [`kit/pkg.sh`](kit/pkg.sh), started qubes-guid by hand for a throwaway qube with the arguments `qvm-start-daemon` uses plus `-f` and `-p`, opened an xterm in the qube and read the property with `xprop`.
3. At the end the stock 4.3.20 set went back (header SHA-256 match for all 5 packages, `rpm -V` clean), and the throwaway qube was removed.

## Environment

Qubes OS 4.3.2 on real hardware, Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, xfwm4 on `:0`. The throwaway qube uses the fedora-44-xfce template with qubes-gui-agent 4.3.21.

## Not covered

A KDE session, the only in-tree user of `-p` (with a string value, `s:`).

## Files

- [`logs/t191v3.log`](logs/t191v3.log): the whole run, with package versions, binary hashes, every case and the restore.
- `logs/<build>-<case>.guid.log`: qubes-guid's output for each case (A: 1000 values, B: 3 values, C: empty item; `main` again overwrote the first `main` files).
- [`kit/`](kit/): the test script, the package helper and the build script.

Written with AI assistance: AI agents ran these tests and wrote this page, with nothing checked by hand.

<!-- models: QubesOS/qubes-gui-daemon#191 -->
## Models used for each step of QubesOS/qubes-gui-daemon#191

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Neon (fourth-pass hunt lanes, 2 Dec; attribution, document evidence) |
| verification | Claude Opus 5.5: bare-metal run of 16 Dec for this tree (this lane); for the old head Claude Opus 5.5 (lane L2-e2e-gui, 12 Dec) and Gemini 4 Neon (hostile verifiers, 2 Dec) |
| code | Claude Opus 5.5 (this lane, RESUBMIT-V3-gui-daemon-2; every changed line written in this session with the edit tool; transcript /srv/lanes/RESUBMIT-V3-gui-daemon-2/out.jsonl on aws2) (one line); the old head's code: unknown (attribution), replaced |
| review | GPT 6.3 Astra (actual model gpt-6.3-astra): this lane's plan, patch and shape rounds 1-3 (COUNCIL/RESUBMIT-V3-gui-daemon-2-PR-191), earlier reviews: unknown (attribution) |
| text | Claude Opus 5.5 (prose_writer.py, clean context, from FACTS.md, the final diff and three merged maintainer PR bodies); cuts and reader test by GPT 6.3 Astra (COUNCIL/RESUBMIT-V3-gui-daemon-2-PR-191-body round 1); the disclosure sentence and the edits listed in that round's RESPONSES.md by Claude Opus 5.5 (this lane); the old body (Gemini 4 Carbon and Claude Opus 5.5, attribution) is replaced |
| kind judgement | [bug:low] from the orchestrator's brief (16 Dec); this lane's critics (GPT 6.3 Astra) agreed: only a dom0 user can reach it |
<!-- /models: QubesOS/qubes-gui-daemon#191 -->
