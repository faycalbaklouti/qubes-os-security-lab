# FINDINGS-EXP-U51-A2: the results of audit EXP-U51 for the public tracker

`docs.patch` in this folder adds the results of audit EXP-U51 (documentation recipes and forum guides) to the tracker: one advisory, one audit notes page and twelve new proof folders, 82 new files in all. It changes no existing file. It was made against tracker HEAD `5660049244aeca07e9f9b1eb8b811fb310e95dcd` (`BASE.txt`), and on 16 Dec at about 09:35 UTC it also applied cleanly (`git apply --cached --check`) to the then-current HEAD `9a6b3483`. `FILES.txt` lists every file. The patch's sha256 is `1f3e8eff7258f4d6d460665cd3bc2c9bf3443abe3cec3531f063208fbbf0b6c1`. Nothing was posted, pushed or queued.

This lane continues FINDINGS-EXP-U51, which was stranded on lanes4. That lane had written only its STATUS, so there was nothing to reuse, and its folder was left as it was. The brief names `R/FINDINGS-EXP-U51/` for the deliverables. Following the runner note, everything is in `R/FINDINGS-EXP-U51-A2/`. The tracker clone was at `/srv/lanes/FINDINGS-EXP-U51-A2/tracker` on aws2, not the brief's `/srv/lanes/FINDINGS-EXP-U51/tracker`, and it was deleted at the end.

## Pages and verdicts

| Finding | Page | Verdict and tag | Sources |
|---|---|---|---|
| 01 GUI domain keeps global Admin API write access after `rwx` -> `ro` or key removal | `advisories/02-outside-threat-model-worth-fixing/84-LOW-OPTIN-sys-gui-keeps-global-admin-write-access.md`; the existing test record `proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions/` (reused, unchanged) | confirmed and strengthened by the verifier, `sec:low` | EXP-U51 `finding-01/poc/20-guiA`, `22-gui-arms`; EXP-U51-ver `u51v-live-part1.log` (1A, 1B), `u51v-live-part2.log` (1C, 2, 3); the EXP-U51-01-FABLE test record; GitHub snapshot of 16 Dec 08:25 UTC |
| 01, revert part: the documented revert leaves the policy for a later qube of that name | the advisory's revert section; `proofs/QubesOS__qubes-doc__gui-domain-revert-leaves-policy/` | shown live in both labs; part of the `sec:low` advisory; not in #11416 or PR #102 | EXP-U51 `22-gui-arms.log` R2/R3, `21-guiBC.log` C/C2; EXP-U51-ver `u51v-live-part2.log` R1-R3 |
| 02 USB controller address | `proofs/QubesOS__qubes-doc__usb-controller-address/` | confirmed, `bug:low` | EXP-U51 `finding-02/poc/*`, patch 0001 |
| 03 highstate resets the Global Config input policy | `proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__highstate-input-policy/` | downgraded: the verifier refuted the default-install claim, `bug:low` | EXP-U51 `21-guiBC.log`, `21-guiB-highstate.log`; EXP-U51-ver part 0, the bare-metal top dirs, `tasks.py` |
| 04 templates page firewall claim | `proofs/QubesOS__qubes-doc__templates-updates-proxy/` | confirmed, `bug:low` | EXP-U51 `50-template-proxy.log`, patch 0003; EXP-U51-ver part 3 |
| 05 arkenfox forum guide | `proofs/forum__11786__arkenfox-autoconfig/` | confirmed, no Qubes OS boundary, `bug:low` | EXP-U51 `111-arkenfox.log`; Mozilla bug 1455601, comment 0 (read through the REST API) |
| 06 `qubes-vm-update` restarts nothing | `proofs/QubesOS__qubes-doc__vm-update-restart/` | confirmed, `bug:low`; #9449 reproduced on 4.3 | EXP-U51 `60`, `80`, `84`, `87`, `87b` logs, patch 0004; `update/qubes-vm.sls` at `320420b8` |
| 07 live mode forum guide | `proofs/forum__38868__live-mode-persistence-claim/` | confirmed by reading, `bug:low` | the guide's text; `anti-forensic.sh` at `6fc59363`, lines 211-215 and 305-307 (fetched) |
| 08 Kali forum guide | `proofs/forum__19071__kali-archive-key/` | confirmed, fails closed, `bug:low` | EXP-U51 `kali-key-check.log`; EXP-U51-ver `kali-and-repodata-checks.log`; Kali's announcement (fetched: key date and SHA-1) |
| 09 `pvgrub2-pvh` package | `proofs/QubesOS__qubes-doc__vm-kernels-pvgrub/` | confirmed, `bug:low` | EXP-U51 `103-pvgrub.log`, `pvgrub-repo-check.log`, patch 0005; EXP-U51-ver part 3 and repodata |
| 10 in-VM kernel options | `proofs/QubesOS__qubes-doc__vm-kernels-in-vm-options/` | confirmed, `bug:low` | EXP-U51 `85`, `86`, `88` logs, patch 0006; `xen.xml` lines 63-73 at `2f4ebb5d` |
| Smaller notes and the checks that held | `docs/audits/exp-u51-2026-12-14.md`, `proofs/QubesOS__qubes-doc__recipes-that-held/` | notes, no finding | EXP-U51 `covered-clean.md`, checked against `lab/logs/10`, `11`, `13`, `41`, `70`, `71`, `90`, `multiboot-bind-check` and `sphinx-check` |
| The verifier's runs | `proofs/QubesOS__qubes-doc__recipe-verification-runs/` | the verifier's logs and scripts | EXP-U51-ver `logs/*`, `scripts/*` |
| Salt file cache (a tracker note of EXP-U51-01-FABLE) | notes page, smaller notes | `bug:low`, seen with test builds only | EXP-U51-01-FABLE `tracker-notes/`, the test record README |

## Duplicates and submission state

Finding 01 was already submitted, as QubesOS/qubes-issues#11416 (posted 15 Dec 12:49 UTC) and QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102 (15 Dec 14:23 UTC). In the GitHub snapshot of 16 Dec 08:25 UTC, both are open, with no comment and no review. PR #102's body was rewritten on 16 Dec at 07:29 UTC, and its head stayed at `0fa1b879` (one commit, `qvm/template-gui.jinja`, 15 lines changed each way). The advisory's fix section follows the new body's wording: the state "removes only lines in the exact form it writes, whoever added them".

The JUDGE-QUEUE has `EXP-U51-01-FABLE-issue` and `-pr` in done, and three superseded EXP-U51 items in held. FINDINGS-EXP-U51 queued nothing. No tracker page covered any of these findings, apart from the reused test record of PR #102. The PCI `permissive=false` point is our QubesOS/qubes-issues#11357 (closed, completed), fixed by QubesOS/qubes-core-admin#1009 (merged 11 Dec).

## Decisions

- **Advisory folder.** The advisory is in folder 02, not 01: the GUI domain is opt-in and rarely lowered later, so it fails the QSB bar of common installations.
- **Advisory number.** Number 84 was the next free one. At about 09:35 UTC it was still free in the tracker on the lab host (HEAD `9a6b3483`), in every other lane's FILES.txt and SUMMARY.md, and in every other tracker clone on aws2. If another lane lands an 84 first, the publisher needs to rename the file and update the two pages that link to it: the notes page (its `[adv]` reference) and the revert record.
- **Revert proof.** The revert part has its own proof folder. The existing test record is the proof linked from #11416 and PR #102, and it stays unchanged.
- **Verifier's logs.** They went into one folder, kept whole. The source-check log is published as an excerpt without two sections: a model count of the finder's lane, and a style check of a draft text that was never sent. `duplicate-check.log` and `teardown-u51v.log` are not published, because neither is evidence for a finding.
- **Patch 0002.** The finder's documentation patch 0002 (GUI domain page) is not published. The fix moved to the Salt formula, and its `grep -rl sys-gui` step would also match the files of `sys-gui-gpu` and `sys-gui-vnc`.
- **Later qube after the revert.** The Fable lane's revert note called this case untested. The finder's R3 and the verifier's R1 and R3 ran it with a qube made by `qvm-create`, so the pages call it shown. Only the backup-restore route stays untested.
- **Scrub.** Lab names, lane names, internal paths and test-qube names were replaced with neutral ones (`test-`, `<workdir>`, `linux-host`, `bare-metal-2`, "this lab"), the same convention as the finder's own copies. A scan of the final patch found no lab host name, lane ID, internal path, instance ID or secret. The only IP address in it is `127.0.0.1`, the updates proxy.

## Where the pages differ from the lane summaries

- Finding 03 follows the verifier: the default-install claim is refuted.
- The finder's summary says the template half of the GUI highstate failed with salt-ssh rc 129. The published log says exit code 20, and the pages use that.
- The finder's README for finding 06 cites domain IDs 1, 5 and 3 from `xl list`. No published log has them, so the page uses the logged `is_outdated=True` values.
- The verifier's check of finding 02 on another lab looked at QEMU's emulated USB controller, not a passed-through one. The pages don't use it as evidence and say why.
- The verifier's part 1 printed empty output for the live calls of 1A and 1B. The dom0 checks after them show the effect, and the script resets the qube and `stats_interval` after each check, so the pages treat those steps as valid. In part 2, the 1C create call failed only because a qube of that name was left from part 1.
- The revert cleanup in the finder's R2 didn't remove `/usr/share/xsessions/sys-gui.desktop`; only the verifier's did. The published cleanup commands are the ones both labs ran.
- In the USB incident, the failed start, the device held by pciback and the recovery come from the finder's notes and unpublished screenshots. The record says so.
- The workaround with both include files emptied by hand was not tested; that state was tested only as the result of the fix. After the revert cleanup, only the calls the labs tried were refused, and the pages say "every call tried".
- The kernel options record says that the AppArmor options never reached the kernel command line. Whether AppArmor was then active was not checked.

## Checks

- `render_md.py --check` on all 14 pages: 0 errors, 0 warnings. The pages were rendered at desktop and phone widths, and the advisory (desktop), the notes page and the record of the checks (phone) were looked at. Wide tables scroll sideways on phones, as they do on GitHub.
- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab` (with `--sec` on the advisory): 0 failures on all 14 pages. WARNs left, each answered:
  - S6 on the `Models used:` line of the advisory and the notes page: the line is one sentence by rule (D2.1), and the publisher and executors look for a line that starts with `Models used:`.
  - W11 on four setup lines (revert record, kernel options record, verification record, record of the checks): each lists package names with exact versions, which stay in backticks (W9). They sit in setup sections, not in explanations.
- `git apply --cached --check` of `docs.patch` against `5660049` and against `9a6b3483`: both apply.

## Council

Item FINDINGS-EXP-U51-A2, kind prose, author `anthropic/claude-opus-5-5` (the model this lane ran on), on the Markdown part of the diff with `FACTS.md` as context. The records are in `R/COUNCIL/FINDINGS-EXP-U51-A2/round-{1,2,3}/`, each with PROMPT.md, the critic's answers, SUMMARY.md and RESPONSES.md. `PLAN.md` and `FACTS.md` are in this folder.

| Round | Critic (cut pass and reader) | Result | What followed |
|---|---|---|---|
| 1 | GPT 6.3 Astra | clean: 42 cuts applied, reader restated the lead | the cuts taken, 2 ambiguities the reader found fixed, 3 flow fixes; all 42 answered |
| 2 | GPT 6.3 Astra | clean: 62 cuts applied, 3 not found, reader restated the lead | cuts taken with 10 rewordings, 3 rejected; 4 clarifications for the reader's questions; 4 factual fixes from my own check against the logs |
| 3 | GPT 6.3 Astra | clean: 40 cuts applied, 3 not found, reader restated the lead | cut text taken with only required facts restored, 4 cuts rejected with reasons; 1 scope fix ("every call tried") |

`council.py` accepts a critique only when the answering model is the one it asked for, so every critique above came from GPT 6.3 Astra, a family other than the author's. Round 3 was the last allowed round, and it was clean. The text that ships is round 3's cut text, with each restoration and rejection listed in round 3's RESPONSES.md. Two kinds of change are in that list. Some restore a required fact: the security grounds' "showed", the evidence tier "Live", the fix's exact behaviour, the revert record's result, the scope "every call tried" and the live mode page's finding sentence. Others are rejected cuts: two lead-rule cuts, the misleading "downgrade", and one possessive pair.

## Models per step

| Step | Model |
|---|---|
| Finding, lab runs, documentation patches 0001 and 0003-0006 (EXP-U51) | Claude Opus 5.5 (1,386 of 1,386 assistant messages, as counted by the verifier) |
| Verification, its runs and scripts (EXP-U51-ver) | Gemini 4 Neon (every assistant message, no fallback) |
| Fix of finding 01, its test record, issue and PR texts (EXP-U51-01-FABLE) | Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5; review by GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 and Claude Fable 5.2 (from that lane's SUMMARY.md) |
| This lane: reading the sources, checking every claim against logs and sources, staging and scrubbing the evidence, writing every page, the checks, the council answers, SUMMARY.md | Claude Opus 5.5 (every assistant message in `/srv/lanes/FINDINGS-EXP-U51-A2/out.jsonl`, 151 of 151 when this was written; no refusal fallback) |
| Review of the pages (council rounds 1-3) | GPT 6.3 Astra |

No Gemini model wrote any page. The brief named Claude Fable 5.2 as the author. The writer gate started this lane on Claude Opus 5.5 because Fable 5.2 was unavailable (`family.note`), so the pages' `Models used:` lines say "text by Claude Opus 5.5" and `council.py --author` was `anthropic/claude-opus-5-5`.

## Not done, and follow-ups

- **Revert part upstream.** The revert part of finding 01 is not in #11416 or PR #102, and nothing was queued for it, because the brief asks only for tracker pages. A judge may decide whether it belongs in a comment on #11416; the advisory says "This part has not been sent upstream".
- **Documentation patches.** They stay unsent, per the user's decision of 14 Dec on non-security submissions.
- **Index pages.** README.md, advisories/README.md and the 02 folder's README.md were not edited, as the brief says. The documentation lanes add the links.
