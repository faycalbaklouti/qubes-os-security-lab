# PLAN: rework of Whonix/qubes-whonix#11 (code and text)

## Problem

At boot, `qubes-whonix-postinit.service` runs `replace-ips` as root. On Whonix-Workstation it rewrites IP addresses in two files in the user's home (`~/.xchat2/xchat.conf`, `~/.config/hexchat/hexchat.conf`) with plain `open()`. The unprivileged user can replace either with a symlink to a root-owned file (root then rewrites IPs in it) or with a FIFO (the service hangs at boot). The open PR fixes this, but its patch was written by a non-Claude model and adds a 46-line hand-written path walker, so it is rewritten here. Kind stays `[bug:low]` (cross-family kind check of 14 Dec).

## Code options

A. Keep the head's approach, re-written: walk each `/home` path component with `O_DIRECTORY | O_NOFOLLOW`, open the leaf `O_NOFOLLOW | O_NONBLOCK`, reject non-regular or root-owned files. About 45 lines, its own mode-to-flags mapping and fdopen handling.

B. An `opener=` for the builtin `open()` (recommended). The two `open()` calls in `replace_ip()` stay as they are and gain `opener=open_config_file`. For paths under `/home/` the opener opens with `O_NOFOLLOW | O_NONBLOCK` (dropping `O_CREAT`/`O_TRUNC`), `fstat`s the descriptor, requires a regular file owned by the owner of the home directory, then truncates if the caller asked for it. Other paths: `os.open(path, flags, 0o666)`, which is what `open()` does by default. About 20 lines; one place holds the rule.

C. Drop privileges (`setegid`/`setgroups`/`seteuid` to the home owner) around the two opens. Kernel permission checks then do the work, but a FIFO still needs `O_NONBLOCK` and a type check, and switching credentials in a root script that also writes `/etc` needs careful restore in every error path. More moving parts than B for the same effect.

Trade-offs: A and B both refuse a leaf symlink and a FIFO. B's ownership check (owner of the home directory, not just "not root") also covers a symlinked parent directory and files of other accounts such as `sysmaint` under user-sysmaint-split, so it needs no component walk. B follows a symlinked parent directory to a file the user owns (A skipped it), which keeps working setups where a dotfile directory is a symlink. C is the most general but adds credential juggling to a boot script.

Maintainer preference, evidence: the existing function uses typed arguments and Python's built-in `open()`; B keeps both and adds one typed function. No maintainer has commented on PR #11 or issue #10, so there is no direct design request.

Left out: the separate non-UTF-8 truncation on write (exists for `/etc` files too, own tracker note), `get_ip_address()` and the `ip_file` write (root-owned `/var/cache` paths).

## Commits and tests

The repository has no test suite (CI: bandit, CodeQL). One fix commit; subject `replace-ips: open /home config paths with O_NOFOLLOW` (kept), body: what was wrong and why, `Fixes #10` last. Checks: `python3 -m py_compile`, pylint with the file's own disables, bandit as CI runs it, an external edge-case harness that runs the real script as root in a container (leaf symlink to a root file, symlinked parent directory, FIFO, hard link to a root file, file owned by another account, regular user file, missing file), and a new end-to-end boot test in a Whonix-Workstation 18 qube on Qubes OS 4.3.2: base, patched, patched reverted, plus the normal-use check (regular `~/.xchat2/xchat.conf` and `/etc/resolv.conf` still updated).

## Text options

1. Reuse the live body. It is about 19,000 characters with full traces in the visible flow and "Tested on" prose outside a spoiler; it breaks the 15 Dec rules.
2. New body from FACTS.md by prose_writer.py (recommended): two short paragraphs (what breaks for whom; what the change does and the one trade-off), then the bold "Testing and verification" fold with three to five sentences and the proof link, one or two plain folds with only the decisive before/after lines, then `Fixes #10` and the one-sentence AI disclosure. The repository's only three merged PRs (#1, #2, #5, all by contributors) have an empty, a one-line and a three-sentence body (text/ex1-3.md; per-file mapping to PR numbers not re-checked, API rate-limited), so the visible part stays at a few short paragraphs.

## Choice

Code B, text 2, confirmed after plan round 1 (GPT 6.3 Astra chose "Revised B and text 2"). Revisions from that round: claim narrowed to "only a regular file owned by the owner of that home directory is rewritten"; descriptor cleanup on every failure, checked in the harness; harness cases for both symlinked-directory outcomes and a non-UTF-8 root file; one plain fold per run (before, after, revert, regression, harness) below the bold testing fold. Title kept. Answers in /srv/lanes/council/RESUBMIT-V3-Whonix-qubes-whonix-PR-11/round-1/RESPONSES.md.

## Body round 2 (pre-judge hold of 16 Dec 08:19Z; code and tree 6efcc31f unchanged)

Problem: the pre-judge held only the body. Its sentence 1 ("On Whonix-Workstation, `replace-ips` runs as root at every boot.") names the script and gives a setting, not the user-visible problem (description skill D2.1, T1). The disclosure sentence has a semicolon (S6).

Lead options:
1. Problem first, no code names (recommended): "On Whonix-Workstation, the unprivileged user can make root rewrite IP addresses in a root-owned file at boot, or make boot hang, by replacing an XChat or HexChat config file in their home with a symlink or a FIFO." Then one sentence on the cause with the two paths, the user-sysmaint-split sentence, and the change paragraph as before.
2. Effect first, setting at the end: "Boot can hang, or a root-owned file can get its IP addresses rewritten, when the user replaces an XChat or HexChat config file with a FIFO or a symlink." Shorter, but it hides who controls it and starts with a passive.
Option 1 follows D2.1 (what breaks, who, when; sentence 1 names no file, function or variable) and matches how issue #10 and the commit message describe it.

Disclosure: one proposition, no semicolon: "Written with AI assistance: an AI model found the bug, wrote the patch and this text, and ran the container and live Qubes OS tests, with no step checked by hand."

Steps: put the lead as the first fact in FACTS.md, regenerate the body with prose_writer.py from FACTS.md, final.diff and the same three merged examples, add the disclosure, then one cut-only prose round (round 3 of this ID, the last one). Title unchanged, so no title file. Folds, decisive lines and proof link stay as in round 1; all their numbers are on the proof page.


Choice after plan round 2 (GPT 6.3 Astra, 3 blocking, all accepted; answers in /srv/lanes/council/RESUBMIT-V3-Whonix-qubes-whonix-PR-11-body/round-2/RESPONSES.md): lead in two sentences, actor first ("The unprivileged user on Whonix-Workstation can make root rewrite IP addresses in a root-owned file at boot, when that file contains one of the addresses being replaced."); one plain fold per run (master, branch, revert, normal use, container edge cases) with command and decisive lines; disclosure "..., without manual verification." Round 3 (prose, cut-only) is the last round of this ID.
