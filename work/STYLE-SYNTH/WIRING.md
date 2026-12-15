# Wiring: making the skills and the checker mandatory

The lines below are ready to paste; nothing here has been applied. The checker ships inside the description skill (`qubes-description-quality/tools/style_check.py`). Installing the skill installs the checker, and every line below can name it by the same path on every host: `~/.omo/agent/skills/qubes-description-quality/tools/style_check.py` (`/root/...` on aws2, `/home/user/...` on the orchestrator's qube).

## 0. Install (once, by the orchestrator)

1. Replace both installed skill directories with `skills/qubes-code-quality/` and `skills/qubes-description-quality/` from this lane dir: on aws2 in `/root/.omo/agent/skills/`, and on the orchestrator's qube in `~/.omo/agent/skills/`. `ops_sync.py` already syncs the skill directories to the tracker's `ops/`, so the checker, its data and its tests travel with them; check that the sync copies subdirectories (`references/repos/`, `references/families/`, `tools/detectors/`).
2. For the linguistic warnings, install spaCy where texts are checked: `python3 -m venv ~/venv-style && ~/venv-style/bin/pip install 'spacy>=3.7,<3.9' pytest && ~/venv-style/bin/python -m spacy download en_core_web_sm`, then run the checker with `~/venv-style/bin/python`. Without spaCy the objective rules still run, and one INFO line reports that the detectors were skipped.
3. Put the lab's public IP addresses, host aliases and instance IDs in a private file and export `STYLE_CHECK_DENYLIST=<that file>` in the judge and lane environments. Add the file to the secrets list of `ops_sync.py` (the encrypted bundle), never to a repository. The checker fails on a match without printing it.
4. Add one line to `ops/RESUME.md`: "Before posting, run `~/.omo/agent/skills/qubes-description-quality/tools/style_check.py` (see that skill's D6); install spaCy and set `STYLE_CHECK_DENYLIST` as in WIRING.md section 0."

## 1. /srv/lanes/AGENTS.md (the lane copy)

After the line that begins `- Patches follow the \`qubes-code-quality\` skill; PR descriptions, issues and replies follow` (section 6), add:

```
- Before the first edit in a repository, read its guide (`qubes-code-quality/references/repos/<repo>.md`); before anything is posted, run `~/.omo/agent/skills/qubes-description-quality/tools/style_check.py` on the final text with `--repo` and `--title`, on every commit message (`--kind commit-msg`) and on the final branch (`--kind shape`). A FAIL blocks the post, and every WARN gets one sentence in the lane note.
```

## 2. /root/.omo/agent/AGENTS.md (and the orchestrator's `~/.config/opencode/AGENTS.md` it mirrors)

After the bullet that begins `- Before writing, revising or judging any patch, PR or issue, also load **\`qubes-code-quality\`**` (section "Required Skills & Prose Subagent"), add:

```
- **Repository guide and mechanical check, every time (user, 14 Dec: "ensure then that this guide is used for everything"):** read `qubes-code-quality/references/repos/<repo>.md` before writing code in that repository, and run `~/.omo/agent/skills/qubes-description-quality/tools/style_check.py` on every final text, title, commit message and branch before it is posted; nothing goes out with a FAIL, and length is reported as information only.
```

## 3. The remote lane header

The header is assembled by the orchestrator's lane launcher; each lane's `prompt.md` on aws2 holds a copy. At the end of its "Writing standard" bullet, after `including the repository's own guide under the code skill's references once it exists there.`, append:

```
Read references/repos/<repo>.md of the code skill before your first edit there, and run python3 ~/.omo/agent/skills/qubes-description-quality/tools/style_check.py on every text, title and commit message you prepare (--kind shape --git <checkout> on every branch); fix every FAIL before you queue anything and answer every WARN in SUMMARY.md.
```

## 4. JUDGE-QUEUE/README.md (lab host)

In "Processing an item", after the line `Also \`qubes-code-quality\` (run C8 on PRs) and \`qubes-description-quality\` (run D6 on every text; a known "no" means fix or hold).`, add:

```
   Mechanical check: run `~/.omo/agent/skills/qubes-description-quality/tools/style_check.py` on the final body (`--kind pr-body|issue|comment|reply|mail --repo <owner/name> --title "<title>"`), on every commit message (`--kind commit-msg --repo <owner/name>`) and on the branch (`--kind shape --git <checkout> --base <base> --last-review <time of the last review by another person>`); paste the output into the judge note with the tree hash it prints, post nothing that has a FAIL, and write one sentence per WARN.
```

## 5. Lane rule files (/srv/lanes/rules/, the orchestrator's /tmp/opencode/completion-20261212/)

| File | Where | Line |
|---|---|---|
| BRIEF.md | after `- Skills for every public item: \`qubes-code-quality\` (the change) and \`qubes-description-quality\` ...` | `- Before the first edit in a repository read \`qubes-code-quality/references/repos/<repo>.md\` and write \`guide read: <repo> <UTC time>\` in the lane note; run \`style_check.py\` (description skill, \`tools/\`) on every planned text, title and commit message before queueing.` |
| CLARITY-RULES.md | replace the line `Also load \`qubes-description-quality\` and run its D6 filter on every item (and \`qubes-code-quality\` C8 on PRs): its budgets decide what stays visible.` | `Also load \`qubes-description-quality\`, run its D6 filter and \`tools/style_check.py\` on every item (and \`qubes-code-quality\` C8 on PRs); length is reference data, and D0 decides what stays visible.` |
| EXP-RULES.md | after the line `Write-ups meant for upstream follow \`qubes-description-quality\` ...` | `Run \`style_check.py --kind issue\` (or \`pr-body\`) on each write-up and \`--kind commit-msg\` on each commit before queueing.` |
| ISSUE-FIX-RULES.md | after the line `Skills: \`qubes-code-quality\` for the fix and \`qubes-description-quality\` ...` | `Read \`references/repos/<repo>.md\` before the first edit, and run \`style_check.py\` with \`--kind pr-body\`, \`commit-msg\` and \`shape\` before queueing; no FAIL may remain.` |
| KIT-RULES.md | after the line `Also load \`qubes-code-quality\` for every patch and \`qubes-description-quality\` for every planned text; ...` | `Read the repository's guide in \`qubes-code-quality/references/repos/\` first, and run \`style_check.py\` on every planned text and commit message before queueing.` |
| PROOF-RULES.md | in the line that begins `Also load \`qubes-code-quality\` (C4: three arms, built as shipped)`, replace `the visible text stays within budget` with | `the visible text passes D0 and its length is reference data; run \`style_check.py --kind pr-body\` after every body edit` |
| REVIEW-RULES.md | after the line `Skills: \`qubes-code-quality\` (C6 for the revision, C8 before queueing) ...` | `Run \`style_check.py --kind shape --last-review <time of the review>\` on the revision and \`--kind reply\` on the reply; a review-gap FAIL means the item waits.` |

`qubes-submission-council` step 6 says "once it exists, `style_check.py`"; replace that phrase with `` `~/.omo/agent/skills/qubes-description-quality/tools/style_check.py` ``.

## 6. Paragraph for judge briefs

```
Load qubes-code-quality and qubes-description-quality (with clear-human-communication), and read the repository's guide (qubes-code-quality/references/repos/<repo>.md) before judging the change. Run ~/.omo/agent/skills/qubes-description-quality/tools/style_check.py on every final text and title, on every commit message (--kind commit-msg) and on the final branch (--kind shape, with --last-review for a revision). Fix every FAIL before posting or hold the item, give every WARN one sentence in the judge note, and paste the checker output and the tree hash it prints into that note. Length is printed as information and is never a reason to cut a needed fact.
```
