# JQ-R1-254-REWORK: judge for R1-254-keyring-revision-v2 (QubesOS/qubes-core-admin-linux#254)

2026-12-14 06:26-06:45 UTC, claude-opus-5-5, no subagents, nothing posted on Matrix.

## Decision: done, posted

The keyring revision that answers marmarek's review is on #254:

- branch `fix/receive-updates-one-transfer` force-pushed with lease `fd8c3383` -> `07d3c73234f7e70b7cbc6a78e290b8e8e2b0a509`
  (signed C639016166787AC6, tree `50ac86da` = tested `cda98ad`, author/message kept);
- title `dom0-update: verify packages with the enabled repos' keys only [sec:mid]`, body replaced in place;
- reply https://github.com/QubesOS/qubes-core-admin-linux/pull/254#issuecomment-7690041101.

Verified through the API: signature valid, `policy/qubesos/code-signing` success, body and reply render (4 folds,
table, AI line last). CI was running at 06:42Z. Record: `JUDGE-QUEUE/done/R1-254-keyring-revision-v2.md`.

## Gates

| Gate | Result |
|---|---|
| lane STATUS done, item and proof read | `done R1-254-keyring-revision-v2 queued`; proof `c3e94171` README identical to the lane copy |
| earlier hold's checks (JQ-R1) | all pass in the raw logs: J1 STAGE 2 `--releasever=4.4` accepted (draft refused), J2-J4 and U likewise, S1-S6 and R1-R4 kept, 15/15 UpdateVM equivalence on Fedora 41 and 44, dnf5 probe |
| maintainer-view review | pass: marmarek's three steps, repo conventions (helper next to qubes-check-reboot-required, test beside its sibling, `dom0-update:` prefix), dom0 reposdir and `/var/lib/qubes/updates` 0770 checked, no new conflicts with open PRs |
| clarity | three edits (dnf4 UpdateVM in "Not run"; `main-again` and `bd41250`/`rework` labels explained) |
| security grounds and priority | first paragraph gives attacker, control, precondition, result and limit; `[sec:mid]` kept |
| duplicates, steer, pacing | no earlier reply or edit; no ITL steer after the cutoff; revision of a reviewed security PR, 37 h after the review |

## Files

- `judgements/QubesOS__qubes-core-admin-linux__254.md`: the full judgement.
- `pr-title-judged.txt`, `pr-body-judged.md`, `reply-judged.md`: the texts as posted.
- `overlap.json`: `git apply --check` of open PRs #90, #228, #236, #242 on main and on the commit.

## Clean-up

Local scratch removed after the push (shallow clone, worktrees, diffs, askpass and gpg wrappers). Remote helper scripts
`/tmp/jq-r1-254-grep*.sh` on aws removed.
