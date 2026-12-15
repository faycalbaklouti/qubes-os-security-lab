# R1-254-keyring-revision-v2: done (judge JQ-R1-254-REWORK, 2026-12-14 06:41 UTC)

All gates passed; the revision is posted on QubesOS/qubes-core-admin-linux#254. It supersedes the held item
R1-254-keyring-revision (`bd41250`, never pushed).

## Posted (each logged in ACTIONS.md at 06:41 UTC)

| Action | Result |
|---|---|
| force-push with lease against `fd8c3383` | `faycalbaklouti/qubes-core-admin-linux` `fix/receive-updates-one-transfer`: `fd8c3383` -> `07d3c73234f7e70b7cbc6a78e290b8e8e2b0a509`. Signed with C639016166787AC6; tree `50ac86da` and message/author identical to the tested `cda98ad`; committer the noreply identity; parent upstream main `f2120f69` |
| title, in place | `dom0-update: verify packages with the enabled repos' keys only [sec:mid]` (was `qubes-receive-updates: accept one transfer at a time [bug:low]`) |
| body, in place | the lane's `pr-body.md` with three clarity edits (60,928 characters, 4 folds, `Related to QubesOS/qubes-issues#11404`, AI line last); copy: `JQ-R1-254-REWORK/pr-body-judged.md` |
| reply | https://github.com/QubesOS/qubes-core-admin-linux/pull/254#issuecomment-7690041101 (the lane's `reply-254.md`, unchanged) |

Checked through the API afterwards: GitHub verification `verified: true, reason: valid`;
`policy/qubesos/code-signing` success "Signed with C639016166787AC6"; `policy/qubesos/maintainer-tag` pending (normal);
`continuous-integration/pullrequest` running at 06:42Z (not waited for). Rendered body: 4 folds with the right
summaries, 1 table, 4 code blocks, AI line last; reply renders as two paragraphs and the AI line. Live title and body
equal the judged files; head shows one commit, `07d3c732`.

## What I changed and why

1. "Not run" in the visible part now names "an UpdateVM with dnf4 instead of dnf5". The proof lists it as not covered
   and the body had dropped it; Debian/Whonix UpdateVMs are a common setup a maintainer will ask about.
2. main fold: one line saying the runs happened after this PR's runs with main's build installed again, which is why
   the log says `main-again`.
3. tests fold: one line saying `rework` is this PR and `bd41250` an earlier, unpushed version kept as a control that
   the tests and the comparison both catch.

Title, reply, `[sec:mid]` and `Related to` kept as planned. Full judgement (gates, evidence, maintainer-view notes):
`/srv/qubes-lab/runs/completion-20261212/JQ-R1-254-REWORK/judgements/QubesOS__qubes-core-admin-linux__254.md`.

## Follow-ups (not done here)

- CI: the GitLab pipeline for `07d3c732` was still running; the GitHub watcher's CI sweep covers it.
- The proof README at tracker `c3e94171` cites `logs/versions.txt`, which isn't in the published folder. The same
  versions are in the README and in every log's environment block, so no claim lacks evidence; a later proof refresh
  can drop the reference.
- The old manifest `items/R1-254-keyring-revision.json` stays where it is (claimed and held by JQ-R1). Pushing it now
  would fail anyway: its lease expects `fd8c3383` and the head is `07d3c732`. A dated note was appended to its held record.
- From the lane: aws2 refused our ssh key at ~05:30Z; `/srv/r1-254-rework` there still needs removing.
- Next step is marmarek's. Any change after his answer waits a day (rule 7e) and gets a new judge item.
- Matrix: the orchestrator may announce the revision; this judge posted nothing there.
