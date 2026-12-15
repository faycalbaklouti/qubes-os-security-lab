# RESUBMIT-CODE-doc: summary (14 Dec 2026)

Both open pull requests in QubesOS/qubes-doc were rewritten smaller by Claude Fable 5.2 as their code author, tested again end to end, passed a council shape round on their final trees, and are queued for a judge as `pr-revision` items. Nothing was pushed or posted from this lane. Nobody but us has written on either pull request, so both items can go out now.

| PR | keep or rewrite | diff before and after (against main `43dfee9c`) | tests | proof | queue item |
|---|---|---|---|---|---|
| [QubesOS/qubes-doc#1787](https://github.com/QubesOS/qubes-doc/pull/1787) | rewrite (shrink): the two policy rules stay (`*` becomes `+444`), the two added sentences go | 4 insertions, 2 deletions before; 2 insertions, 2 deletions after | Read the Docs build with warnings as errors: 0 warnings on main and on the commit; sphinx-lint clean; style-check on commit message and tree: 0 failures, 0 warnings; council: plan round blocking and answered, patch round clean, shape round clean with 3 ship verdicts on tree `a2102025` | re-run on bare-metal Qubes OS 4.3.2: page as written, changed, reverted, and examples 1 to 4: `proof-for-publish/QubesOS__qubes-doc__1787-connecttcp-one-port/` | `JUDGE-QUEUE/items/RESUBMIT-CODE-doc-1787.json` |
| [QubesOS/qubes-doc#1788](https://github.com/QubesOS/qubes-doc/pull/1788) | rewrite: steps 6 and 8 keep the page's commands, `scrypt` decrypts each part to a file from `mktemp`, and `gzip` and `tar` get it only if `scrypt` succeeded; the second loop and the added sentences go | 16 insertions, 1 deletion before; 6 insertions, 2 deletions after | the same build, lint and style checks, all clean; council: plan round blocking and answered, patch round clean, shape round clean with 3 ship verdicts on tree `3f3e1257` | backups made by bare-metal Qubes OS 4.3.2, restored on a system without Qubes tools: 56 modified runs with the page's commands and with the change, the reverted arm, untouched restores in three compression modes, dash and bash, wrong passphrase, mistyped directory: `proof-for-publish/QubesOS__qubes-doc__1788-extract-only-verified-parts/` | `JUDGE-QUEUE/items/RESUBMIT-CODE-doc-1788.json` |

## The two commits

| | #1787 | #1788 |
|---|---|---|
| Commit (unsigned) | `a7918c812f266cea01c90695e00db3c5a89345bb` | `8fd757e103c1065026e206fa4858e3090180e784` |
| Tree, as reviewed in the shape round | `a21020259af9b1281331ed85d577d952d69df073` | `3f3e1257c7e07ff2a71bfd1fc1ed93860aee9a83` |
| Replaces the PR head | `fb42d7b38ba70d4f84b9d0c5f9e79048d8737ec6` | `5a2771e98b55146be282f0da6d1f7cfddbf63c28` |
| Subject | Limit qubes.ConnectTCP examples to one port | Emergency restore v4: extract only verified parts |
| Bundle | `PR-1787/qubes-doc-1787.bundle` | `PR-1788/qubes-doc-1788.bundle` |

Parent of both: main `43dfee9c459220c6460312505deecd9e7cc1e681`. Author and committer: faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>. One commit each, no trailer. `r4.3` has both files unchanged, so both commits apply there too.

## Results in one line each

- #1787: with the page's `*` rule a service on port 8443, named in no rule, answered the client qube; with `+444` dom0 refused it; with the change reverted it answered again. Examples 1 to 4 work with the change.
- #1788: with the page's commands single flipped bits ended up in the extracted `private.img` or `qubes.xml` in 53 of 56 runs, with exit status 0 whenever the last part was the modified one; with the change in none. Untouched backups restore to the same image and the same `qubes.xml`.

## Who wrote what

- Patches, commit messages, decisions, plans, fact lists, push instructions, proof READMEs and queue items: Claude Fable 5.2, this lane. Transcript `/srv/lanes/RESUBMIT-CODE-doc/out.jsonl` on aws2: 809 of 809 assistant message records are `anthropic/claude-fable-5-2` (counted 17:27 UTC; the refusal fallback never answered).
- Critics in every council round: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5. The shape reviews that count are GPT's and Gemini's; Opus is the author's model family.
- Not kept from the earlier heads: the sentences and the verification loop that a Gemini review lane worded and a judge session on Claude Opus 5.5 committed. Details in each `DECISION.md`.
- The PR texts are not written here. Each `FACTS.md` is the fact list for the prose step, and each `traces.md` has the folds cut from the published logs.
- Open: the finder's exact model. The judge's record for lane EXP-U28 says only "Claude models", and that lane's transcript is on neither aws2 nor the lab host. The judge has to read it from the workstation's session store before the `Models used:` line is written. The two proof READMEs say it in words until then.

## Council records

`COUNCIL/RESUBMIT-doc-1787/` and `COUNCIL/RESUBMIT-doc-1788/` on the lab host (`/srv/lanes/council/...` on aws2): three rounds each, with `SUMMARY.md`, the three critiques, `RESPONSES.md`, and `TREE` in round 3. Each PR folder has `PLAN.md` with the options and the choice.

## Proof folders for the judge to publish

- `proof-for-publish/QubesOS__qubes-doc__1787-connecttcp-one-port/`
- `proof-for-publish/QubesOS__qubes-doc__1788-extract-only-verified-parts/`

Both READMEs pass `style-check --kind issue` with 0 failures; the one warning each is the length of the `Models used:` line. No lab host, qube or lane name is in either folder.

## For the orchestrator

1. Unconfirmed security lead, not submitted: steps 1 and 7 of the same emergency restore page extract the backup's outer tar archive, which nothing authenticates, into the working directory. In a container the page's own commands wrote files of the archive's choosing there, and step 3 then wrote through a planted link. `TRACKER-NOTES.md`, item 1, with `lead-outer-tar/`. It needs its own verifier lane and duplicate search before anything is sent.
2. Non-security notes, tracker only: wording nits on the firewall page and small things on the restore page (`TRACKER-NOTES.md`, items 2 and 3).
3. qubes-doc#1780 (theme change by maiska, open) re-indents both pages. If it is merged first and a commit no longer applies, the item comes back to this lane.

## What went wrong on the way, and the repair

- After the second context compaction I made one page edit (quotes around `$f_enc`) before reloading the skills. After the reload and the review history of qubes-doc#1052 I took it out again; the tree is the one council round 2 reviewed.
- I stopped a proof pass in the middle of two trials, which left one flipped bit in each of two test backups. The next pass showed it. Both bits were flipped back from the trials' seeds, all three files matched the sums taken in dom0, and the final pass ran on those.
- The first timing figure (5.1 s per `scrypt` run) came from the lane host, a virtual machine with KSM switched on. It was measured again on an idle bare-metal dom0 with KSM off: 2.4 s per run. The ratio the design choice rests on is the same.

Details: `NOTES.md`.

## Cleanup

No VM was created. On the two bare-metal hosts the three throwaway qubes, the policy file and the work directories are gone (checked on both hosts after the last run; start and end lines are in each host's `SWAP.log`). On aws2 the lane keeps the three test backups (391 MB) in case an item comes back; test archives, restored images and built HTML are deleted.
