# PLAN: QubesOS/qubes-mgmt-salt-dom0-virtual-machines#101 (revision)

## Problem
The sys-gui-vnc and sys-gui-gpu pillar files write the dom0 user's shadow hash field into YAML unquoted. When
that field is locked (`!!`, `!$6$...`) or `*`, YAML reads it as a tag or alias, and every dom0 Salt run fails
to render the pillar while the pillar top is enabled (QubesOS/qubes-issues#11389).

## Code options
A. Keep the PR as is: quote the value and replace the `123456` fallback for an empty field with `!`.
   Con: the fallback change has no observed effect. The GUI qube never receives this key
   (`qubesctl --dom0-only --id=sys-gui-vnc pillar.items` has no `qvm:sys-gui-vnc-vm` key with either file,
   earlier proof t101b.log), so its state already uses its own default `!`. Two problems in one PR.
B. Quote only: `password-hash: '{{ password_hash }}'` in both files (+2 -2). Same idiom as the file's own
   `admin-global-permissions: 'rwx'` and `password: '!!'` in qvm/sys-gui-template.sls. A crypt(3) field never
   holds a single quote, so single quotes are enough.
C. Use the `|yaml` filter: `password-hash: {{ password_hash|yaml }}`. The repo uses it, but only for lists;
   for one scalar it hides the intent and adds a dependency on Salt's dumper output for strings.
Maintainers' preference: B. Smallest diff, the file's own idiom; the repository's merged PRs are one-line
policy or default changes with a one-sentence reason (guide section 6, e.g. #91, #99). Choice: B. The finding that the
hash never reaches the GUI qube goes to a tracker note, not this PR.

## Commits
One commit (no unit tests exist; CI only builds). Subject `Quote password hash in sys-gui pillars`
(plain imperative, no prefix: 52 of 55 recent subjects have none). Body: why, then
`Fixes QubesOS/qubes-issues#11389`. Author faycalbaklouti noreply, unsigned (judge signs).

## Verification
perf2bm (bare-metal Qubes OS 4.3.2 dom0, KSM off), under /root/e2e/LOCK. No installed file is changed: in a
private mount namespace a test shadow file is bound over /etc/shadow and the candidate pillar file over
/srv/pillar/base/qvm/<file>. Arms: stock file, new file, reverted (base file from git). Cases: normal `$6$`
hash, `!!`, `!$6$...`, `*`, empty. For each: `qubesctl pillar.get qvm:<vm>-vm:password-hash` and a no-op state
(`qubesctl state.single test.nop`) to show that dom0 state runs fail before and work after. Both files
(vnc and gpu tops). Regression: normal hash and empty field render the same as stock.

## Text
PR body by prose_writer.py from FACTS.md; visible part: what breaks (dom0 Salt runs fail when the user's
password is locked), cause (unquoted YAML), fix (quote it), 3-4 sentences. Bold Testing fold with 3-5
sentences, one trace fold with the decisive lines. Title `Quote password hash in sys-gui pillars [bug:low]`.
Last lines: `Fixes QubesOS/qubes-issues#11389`, then the disclosure sentence.

## Decision
After round 1 (GPT 6.3 Astra, blocking 4, all answered in round-1/RESPONSES.md): option B. Verification
changed to installed RPMs built from base and branch, the state check to
`qubesctl state.sls qvm.default-guivm test=True`, one plain fold per run under the bold Testing spoiler,
`Fixes` kept only with the issue edit applied first (else `Related to`).

## Pre-judge hold, automatic round 2 (16 Dec, after 10:16 UTC)

The disclosure sentence says the AI "built and tested the packages in dom0", but the RPMs were built with rpmbuild in a fedora:41 container (proof README, Build line); only the test ran in dom0. Change: cut "built and" so it says "tested the packages in dom0 of a Qubes OS 4.3.2 test install". Nothing else in the body, the title, the code or the tree changes. The orchestrator decided one cut-only prose round for this (ORCHESTRATOR-DECISIONS.md), so no plan round is run: round 4, granted by that decision. The issue edit of QubesOS/qubes-issues#11389 stays an order dependency (depends_on RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11389-r2).
