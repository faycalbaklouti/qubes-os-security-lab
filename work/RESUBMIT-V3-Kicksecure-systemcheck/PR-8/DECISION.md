# Kicksecure/systemcheck#8: decision

skills loaded: qubes-code-quality, qubes-submission-council, qubes-description-quality, clear-human-communication 2026-12-16T05:50Z
guide read: no references/repos/systemcheck.md exists (code skill, lab STYLE-* dirs); used the repository's own AGENTS.md, agents/security.md, CONTRIBUTING.md and `git log -- etc/sudoers.d/systemcheck` as the guide 2026-12-16T05:55Z

PR state read 2026-12-16 (GitHub snapshot taken 2026-12-16T05:11:57Z): open, not draft, head
`e56b3410f0cb18e8d396b345b0ae0e05a5fc3128` on `fix/remove-legacy-log-sudoers-rules`, base `master`
`53be64f2657bc055d1c730dafa3f8c9b56f6536e` (still master's tip, checked with a fresh clone). No
comments, no reviews, no labels. One commit, one file, 0 additions, 7 deletions.

## Decision: rewrite the commit, same tree

The change itself is right and is what I would write; the code doesn't change. The commit is
written again in this lane because:

1. The patch was written by Gemini (attribution.json: step `patch`, Gemini 4 Neon and Gemini 4
   Carbon in session ses_da7909c37ffe5Dsrj3QQ4YhLsW). The rules say Gemini-written code is written
   again in this lane, keeping its behaviour. I re-did the five deletions by hand in a fresh
   checkout of master in this session (Claude Opus 5.5). The resulting tree must equal the tested
   head's tree `bac8eb6d9de9b793d3ccaec8434f37cc68df1d4b`; if it does, the 13 Dec end-to-end proof
   applies unchanged.
2. The old commit message was wrong and out of style: subject starts with `[low priority]` (tags go on
   titles only), the body says "four" rules (the diff removes five), says it was verified in a
   "Debian trixie container" (the proof is a Qubes-Whonix 18 run), and has `Fixes #7` twice.

## Owner of the state (C1.2)

- Owner: `etc/sudoers.d/systemcheck`, the only file that grants `user` these sudo rules.
- What already does the job: `usr/lib/privleap/conf.d/systemcheck.conf` actions
  `read-journalctl-logs-this-boot`, `read-journalctl-kernel-logs-this-boot`, `read-apparmor-info`
  (`AuthorizedUsers=systemcheck` only) behind the `log-checker-*` wrappers that `user` may call,
  and the `anondate-*` actions with fixed arguments.
- Siblings: `check_services.bsh`, `check_anondate.bsh`, `preparation.bsh` and `log-checker` call
  `leaprun` for all of these; `check_kernel_messages.bsh`, the caller the `dmesg ""` rule's comment
  names, was deleted in `aa6594e7`; `git grep` on master finds no `sudo` call of the removed commands
  in `usr/` or `etc/` (two HTML hints tell a human to type `sudo journalctl ...`, which asks for a
  password and is unaffected). No sudo calls of them in helper-scripts, sdwdate, whonix-firewall,
  security-misc or tb-starter either (lab clones).
- Places this patch changes: `etc/sudoers.d/systemcheck` only.

Duplication count (C3.7): not applicable, deletion only (0 added lines).

## What it keeps and why (C1.5 must-keep-working)

- `onion-time-pre-script` and `fuser` rules: the helper-scripts sudo fallback still uses them.
- `journalctl --boot --no-pager -u whonix-firewall` and all `systemctl status` rules: out of scope;
  the firewall log action in privleap is already open to `user` ("considered safe to expose
  directly"), so that rule crosses no boundary. Cleaning up other obsolete rules is the
  maintainers' call and would widen the PR (C3.3).
- `test -x /usr/bin/test` probe rules: still used by the sudo self-check.

## Tests (C4.7 commit layout)

The repository has no tests of its own; per its AGENTS.md they live in org-ai-assisted/dist-ai
(`usr/share/systemcheck-tests`), which its CI (`consumer-dist-ai-tests.yml`) runs. No test is
added: the behaviour (a sudoers rule no longer exists) is checked by `visudo -c` and `sudo -l`
in the end-to-end run, and a dist-ai test would live in another repository. So the branch is one
fix commit, and the commit split rule has nothing to split. The dist-ai `systemcheck-tests` suite
is run on base and on the new head as the regression check (it reads `etc/sudoers.d/systemcheck`).

## Kind

`[bug:low]` kept, same as #7. Reason: the rules only matter where `user` can run sudo at all; on a
default Qubes-Whonix 18 install `user-sysmaint-split` makes `/usr/bin/sudo` unexecutable for
`user` (exit 126 on both builds in the proof). What the rules add elsewhere is a passwordless
read of the raw journal, as root, that skips privleap's log-checker. That's
hardening in the project's own design, with no boundary break demonstrated, so `bug`, `low`.
