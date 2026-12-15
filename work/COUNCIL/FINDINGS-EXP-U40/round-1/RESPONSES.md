# Round 1 (plan): answers to every point

Author: Claude Fable 5.2. Each point is accepted with the change, or rejected with the reason and its evidence.

## openai/gpt-6.3-astra

Blocking

1. The window test is overstated ("closed GTK's unmapped 1x1 window before the real window existed"). Accepted. The pages say what the logs show: the first test sent a close request to an unmapped 1x1 window; closing the visible window made GNOME Software exit with the plugin installed and not without it.
2. Redaction checks miss IPv6 and standalone identifiers. Accepted. The scan now covers the whole set of published files and their names: lane and audit IDs, the short tag derived from them, qube-name prefixes, host aliases, `ip-N-N-N-N` names, instance IDs, the lab's private and public IPv4 addresses, global IPv6 addresses, token and private-key patterns. Every other dotted quad is listed for inspection instead of counted as clean. SUMMARY.md records the actual output of the scan.
3. The minimal-template traffic test needs its own inconclusive verdict. Accepted. The audit page and the comparison README carry it as a separate result: both minimal templates loaded the firewall rules, no permitted packet reached the uplink, so the run doesn't show whether the rules filter.

Non-blocking

- Lead distinguishes new findings from earlier results reproduced on Debian. Accepted.
- "Packaging and availability" conflates two things. Accepted, see Opus blocking 2.
- Findings table right after the verdict. Accepted.
- Evidence labels (fresh or updated templates, package comparison or live copy, built or installed and run, which clone ran GNOME Software, dom0 side on the Debian clone only). Accepted; the three unsupported observations are left out.
- One copy of each shared log. Accepted. Each log exists once. Where a run log is cut, the build script asserts that header plus parts rebuild the source file, and SUMMARY.md records the checksum of the whole file after the replacements.
- Before, after and revert for the tested change; conditions and outcomes for the comparisons. Accepted.
- State stock, patched and reverted separately, name the tested receiver, say dom0 wasn't tested. Accepted.
- Disclosure uses model names and roles from the records. Accepted.
- Render at desktop and phone widths in light and dark, check links, anchors and alt text, style failures resolved, warnings explained, clean review of the combined diff, apply to the recorded base and compare. Accepted.

## anthropic/claude-opus-5-5

Blocking

1. Lane names stay in the raw files. Accepted and done before writing. Replaced in content and in file names: the qube-name prefixes of both passes, the IDs of this and of earlier audits, the unrelated audit's entries, lab scratch paths, the two host aliases, and the short tag (`u40`, `U40`) wherever it occurs, script names and test file names included. The tag is replaced by a tag of the same length, also inside the `od -c` byte dumps (86 places), so sizes, offsets and the traceback positions in the logs stay consistent. The scan has `(?i)EXP-U\d`, `(?i)u40`, `\be2e-`, `FINDINGS-`, `JUDGE-QUEUE` and `lanes/` among its patterns and reports 0 hits on 221 files. Earlier results are named on the pages by what they show, with links to their proof folders.
2. The plugin not being in R4.3 is not a bug. Accepted. `bug:low` covers the Debian package only (`Architecture: all` with an x86-64 library, unversioned dependency, the lintian errors). The R4.3 availability is stated once as context.

Non-blocking

- Say why option A doesn't break the reuse rule, and open the rerun README with a table mapping earlier results to their folders. Accepted.
- Rename the rerun folder to `QubesOS__templates__debian13-reruns`. Accepted.
- Page order: result, findings, reruns, checks that found nothing, how it was audited (by role), not covered. Accepted.
- A "Not covered or inconclusive" list with the five items named, and Debian 12 in finding 1 from the package table, not a live copy. Accepted.
- One row for the `.theme` observation and a follow-up note in SUMMARY.md. Accepted.
- Finding 3: quote the commit subject, state the inference with its reason, give the reason it isn't `sec`. Accepted.
- Label the instrumented run and the stock-plugin run separately; say once that qubes-manager#460 isn't affected on Debian 13. Accepted.
- Parts joined give the scrubbed original; checksums in SUMMARY.md. Accepted (see above).
- No model names in body text. Accepted; the checker fails them anyway.
- Disclosure line with models from the records, after checking this session's own transcript for fallback turns. Accepted.
- No binaries, no LFS objects. Accepted and checked: all 221 files are text. One log holds two NUL bytes that `ps` printed after SELinux contexts, so git treats it as binary; docs.patch is made with `git diff --binary` so the file arrives unchanged, and SUMMARY.md says so.
- Publish only the numbers of the rerun comparison. Accepted.
- Style points (subject length, possessives, the first sentence of the audit page). Accepted.

## ai-gateway/gemini/gemini-4-neon

Blocking

1. Model name in body prose. Accepted (same as Opus).
2. `KSM` and "nested lab" fail the checker outside a timing or memory claim. Accepted in the second form the critic offers, because the task brief requires the KSM state in every README: each page states the KSM state per run and says in one sentence that no result on the page depends on timing or memory accounting. The phrase "nested lab" is not used; the pages say "Qubes OS 4.3.2 running in a virtual machine".
3. Lane IDs, second qube prefix, unrelated entries, paths, and a blanket IPv4 scan. Accepted except for one part. Done: all lane and audit IDs, both qube prefixes, the short tags, scratch paths under the lane directory. The two lines that another audit wrote to the shared host's log, which the runner printed with `tail`, are left out of the published runner log, and the README says so. The IPv4 scan is not blanket: it has the lab's ranges and addresses as patterns, an allow-list for loopback, Qubes-internal and documentation ranges, and prints every other dotted quad with a sample line (27 distinct, all package versions in package lists). Rejected: replacing generic work-directory paths such as `/root/e2e/` and `/root/completion-20261212/`. They are not in the brief's list, they identify no host, and 547 and 246 already published proof files contain them (`grep -rIl` over `proofs/` at base 57913c40).
4. "None beyond it" drops 13 differing paths. Accepted. The pages give all five numbers: 366 shared paths, 267 identical, 86 text files that differ in the first line only, no text file that differs beyond it, 12 binary or compressed files, 1 symbolic link.
5. A qrexec rerun under a core-agent-linux folder name. Accepted through the rename above.

Non-blocking

- 11 builds are the stock build and 10 pull requests. Accepted; the pages list the ten numbers.
- Name `main`, `release4.3` and the installed version for qubes-desktop-linux-common. Accepted.
- Both rerun scripts and logs go into the comparison folder. Accepted and done.
- Place the `.theme` observation, the confinement and handler observations and the inconclusive traffic result explicitly. Accepted.
- Step verbs and model names in the disclosure line, no "lane". Accepted.
- `--repo` on the style check, one sentence per WARN in SUMMARY.md, compare the scrubbed working-tree files with the result of applying the patch to a fresh clone, remaining deliverables. Accepted.
- D0 points on the plan's wording (possessives on things, three code spans in a sentence, semicolons, the long sentence, passive narration, process words). Accepted for the pages. "Three-arm" and "lane" don't appear on any page; the checker fails both.

## Choice

Option A in all three sets, as all three critics chose, with the rerun folder renamed. Final layout:

- `docs/audits/exp-u40-2026-12-14.md`
- `proofs/QubesOS__qubes-linux-utils__debian13-file-name-allowlist/`
- `proofs/QubesOS__qubes-gnome-software-plugin__debian-package-and-quit-on-close/`
- `proofs/QubesOS__qubes-core-agent-linux__drop-unsolicited-na-debian-only/`
- `proofs/QubesOS__qubes-desktop-linux-common__appmenus-invalid-utf8/`
- `proofs/QubesOS__templates__debian13-reruns/`
- `proofs/QubesOS__templates__debian-minimal-gnome-comparison/`
- `proofs/QubesOS__templates__flatpak-and-gnome-software/`
