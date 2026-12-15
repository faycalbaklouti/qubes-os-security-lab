# Plan: publish audit U34 (Qubes OS R4.4 development system and regression set) in the tracker

Problem. The audit installed the R4.4 development version from the signed weekly ISO, checked its sources, and re-ran the reproducers of 19 of our open PRs on it. Its results sit only in lab records: no new security issue, 18 of 19 bugs still present on `main`, two small non-security bugs, two confirmations of known findings, one documentation note, and corrections from a second pass. The tracker must show all of it, with raw logs, to a reader who was not there.

Facts that bind the plan (checked, not assumed):
- The publisher runs `git pull --ff-only` and `git apply --3way docs.patch` in the tracker, then the gate (`git add -A`, link and issue-inventory check, secret scan). One failing hunk drops the whole patch.
- The gate fails on any full URL to a qubes-issues issue outside its fixed inventory, and on any Markdown link to a file that does not exist. Image links are not checked.
- Every PNG at the tracker head is a Git LFS pointer. A PNG that arrives inside a patch is stored as a plain blob or fails the LFS filter, so a patch cannot carry screenshots correctly.
- The style checker (`--kind issue`) fails a page on lab qube names, lab host names, internal IDs, model names outside a final `Models used:` line, and on "KSM" or "nested lab" in a sentence without a timing or memory word. Both existing proof pages this audit touches already fail it.

## Decision 1: where the material goes

- A. One audit notes page, four new proof folders (install and sources, regression set, initial-setup bug, template-repository bug), and two dated sub-records with their own short README inside the existing proof folders of the two known findings (Xen fixes missing in the development build, extra RPM keys in dom0). Only new files.
- B. Same, but edit the two existing proof READMEs in place.
- C. One folder for everything.

Trade-offs. B keeps one README per finding but can conflict with the documentation rewrites running now, and a conflict drops the whole patch. It also makes me the owner of pages that fail the checker for reasons I did not write. C is simple but hides two findings that already have a folder, against the rule to reuse it. A reuses the folders, adds no conflict risk, and leaves index pages and existing text alone. Choice: A. No advisory page, because no finding of this audit is a new security issue. The two security-tagged items are duplicates and the page says where they already live.

## Decision 2: the regression set

- A. One proof folder for the run: one environment, one boot, shared version pins and helper scripts. Its table links each PR's log and the PR's existing proof folder.
- B. A subfolder with a README in each of 18 existing per-PR proof folders.

Trade-offs. B is the literal reading of "reuse a folder", but the claim here is different from each folder's claim (fix proven on 4.3.2 versus bug still on `main`), the pins and scripts would be copied 18 times, and a reader could not see the set as a whole. Choice: A, with a link per row to the existing folder.

## Decision 3: raw files

Publish the logs and scripts that a claim rests on, verbatim, and leave out lab plumbing (boot helpers with the lab passphrase, the kickstart with passwords, SSH setup, the ISO file list). Scrub host names, addresses, instance IDs and the internal run names. Keep the test qubes' own names in raw logs, as every other proof folder does, and use role names in prose. Rename published files whose names trip the checker. From the second pass publish the complete logs once and link line ranges, except its source-audit log, which quotes internal records. Add two small logs of my own source checks where I correct the first pass.

## Decision 4: screenshots

- A. Leave all screenshots out.
- B. Text-only patch. Deliver the seven PNGs as a file tree with the same paths for one LFS-aware copy step. READMEs embed them, and also carry the decisive text (the dialog wording, the measured numbers), so each page stands if an image is late.
- C. Put the PNGs in the patch as binary hunks.

Trade-offs. C breaks the LFS rule or the apply. A loses the only evidence that the widget crash and the setup dialog were seen. Choice: B, with the extra step written out in the summary for the publisher.

## Decision 5: verdicts and corrections

The second pass wins where it differs, and the page says so in a "Corrected by the second pass" list. I add what I found while checking raw logs: the commit that added one development key is not the one the first pass named, the widget-crash capture was taken 33 minutes after that run (the dialog is absent at 14:37 and present from 15:03), the second pass's first re-run of the firewall probe failed with a shell error before its clean re-run, and the one-off "new connection" is called "not reproduced in 11 later probes", not "refuted", because its cause was never found.

## Decision 6: reading order of the notes page

Result first, in plain words, with no code names in the first sentence. Then what was audited (versions, commits), how (evidence tiers, with the load on the lab host stated), the findings table (verdict, tag, where it went, proof), the regression table (PR, tag, result, log), what was checked and found clean, what was not covered, and the model line last. Numbers appear next to a link to the log that holds them.

## Decision record after round 1 (blocking from all three critics; answers in round-1/RESPONSES.md)

- Paths. `docs/audits/exp-u34-2026-12-14.md`. New folders under `proofs/`: `QubesOS__r4.4-devel__install-from-weekly-iso/`, `QubesOS__r4.4-devel__open-pr-regression-set/`, `QubesOS__qubes-anaconda-addon__initial-setup-stops-at-first-failure/`, `QubesOS__qubes-core-agent-linux__devel-templates-keep-r4.3-repos/`. Dated records in existing folders: `QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/installed-system-2026-12-14/` and `QubesOS__qubes-release-anaconda__extra-rpm-keys/devel-install-2026-12-14/`. Only new files (1A), one regression folder (2A).
- Claim scope. The result is stated for the R4.4 development packages: 17 bugs reproduced in full, 1 with its conditions confirmed, 1 not runnable. `main` is claimed for the files under test, on the pin logs and a new source-check log.
- Raw files. Lab qube names become `test-<role>` in every published file. Internal run names lose their prefix. Host names and addresses get the tracker's own placeholders. Paths stay. The re-check logs live once, in the install folder. Five public source-check logs replace the internal source-audit log.
- Screenshots (4B changed). A test of the publisher's sequence gave a raw PNG blob in 2 of 4 runs, so docs.patch has no image, no embed, and no claim that needs one. Four captures and an embed patch are delivered next to it as one later LFS-aware step.
- Verdicts. Final verdicts only, each checked against its raw log. No corrections list and no "first pass" or "second pass". A sentence next to a log where that log says something else or a run failed.
- Issue references. Plain `QubesOS/qubes-issues#N` for issues outside the gate's inventory.
- Every new page: written by Claude Fable 5.2, ends with a `Models used:` line from the transcripts, states the KSM state with the timing and memory scope, passes `style-check --kind issue` with no FAIL, and is rendered on desktop and phone in both themes. `check_index.py`, the secret scan and `render_md.py --check` run on a clean checkout with only docs.patch applied, before each council round.

What the readers of this tracker would prefer: the user's rules ask for plain English, the outcome first, raw traces reachable, honest scope, and no duplicate records (tracker AGENTS.md section 4, the brief). Maintainers who land here from a PR want the row for their PR and its log within one click, which Decision 2A gives.
