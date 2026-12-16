# Council FINDINGS-R2-CORE-A2, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-pages.patch: openai/gpt-6.3-astra | 27 cuts applied, 0 not found | - | - | 69 s |
| reader docs-pages.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 47 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-pages.patch

Cut text: `/srv/lanes/council/FINDINGS-R2-CORE-A2/round-1/cut-docs-pages.patch` (27 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "for the other findings of the same audit" WITH "for the other findings"
- REPLACE "For the other two, nothing is dropped on the 4.3 branch, and for the volume list nothing is dropped on `main` either." WITH "On 4.3, neither remaining call filters results. On `main`, the volume list is still unfiltered."
- REPLACE "So a GUI domain limited to three qubes received this stream when it called `admin.vm.Stats` on dom0" WITH "A GUI domain limited to three qubes got this `admin.vm.Stats` stream from dom0"
- REPLACE "which is the shipped default and a different matter" WITH "the shipped default"
- REPLACE "Deny the two services for the GUI domain in a policy file that sorts before the default one. In dom0, create" WITH "In dom0, deny both services to the GUI domain in"
- REPLACE "This was not run in the lab; it follows from the policy rules." WITH "This follows from policy rules and was not tested."
- REPLACE "Neither was sent upstream. The audit sends only security fixes since 14 December 2026, and the maintainers" WITH "The maintainers"
- REPLACE "Three audits of 13 and 14 December 2026 are on this page:" WITH "Three audits checked"
- REPLACE "It also reproduced an issue that was already open, and found a metadata leak to a limited GUI domain that stays here." WITH "It also reproduced an open issue and found a metadata leak to a limited GUI domain, recorded only here."
- REPLACE "The firewall qube work has [its own page][p11352]; its results are only listed here." WITH "For details, see the [firewall qube audit][p11352]."
- REPLACE "The Xen review had no second model family check it." WITH "No second model family checked the Xen review."
- REPLACE "The two security findings have their own proofs, which the pull requests link:" WITH "The pull requests link both proofs:"
- REPLACE "Two global read calls of the Admin API answer a GUI domain with everything on the system, although the policy lets that GUI domain manage only its own qubes." WITH "Two global Admin API reads return system-wide results even though policy limits the GUI domain to managing its own qubes."
- DELETE "The lines that matter:"
- DELETE "The scope of `sys-gui` was then narrowed to three qubes."
- REPLACE "Its first line, `0`, is the success code of qubesd; the rest is the payload." WITH "The first line (`0`) means qubesd succeeded. The payload follows."
- REPLACE "The secret marker appeared in no stream (`secret_marker_present: false` for every stream in [events-scan.txt](events-scan.txt))." WITH "[events-scan.txt](events-scan.txt) reports `secret_marker_present: false` for every stream."
- REPLACE "The 20 events of the `admin.Events` streams that name a qube outside the scope are of three kinds." WITH "The 20 `admin.Events` entries naming out-of-scope qubes fall into three groups."
- REPLACE "The test qubes carry role names in these logs, in place of the names they had on the lab system." WITH "The logs use role names instead of lab names for test qubes."
- REPLACE "The template `other-dvm` is a disposable template assigned to dom0:" WITH "`other-dvm` is a disposable template assigned to dom0:"
- REPLACE "So this run shows that the three calls were accepted; it does not show that the private volume of the disposable reached the GUI domain's qube." WITH "The run confirms acceptance of all three calls, not transfer of the disposable's private volume to the GUI domain's qube."
- REPLACE "Qubes OS 4.3 builds its Xen 4.19.6 hypervisor with xenoprof, an old profiler that Qubes never uses. The build option is `CONFIG_XENOPROF=y`." WITH "Qubes OS 4.3 builds Xen 4.19.6 with `CONFIG_XENOPROF=y` but never uses the old profiler."
- DELETE "The decisive lines."
- REPLACE "Virtual system, stock, where oprofile is not initialised" WITH "Virtual system, stock"
- REPLACE "The one difference between the two regression runs is XSA-296:" WITH "Only XSA-296 differed between runs:"
- REPLACE "The 11 and 12 numbered earlier probe runs are not in this folder." WITH "This folder omits probe runs 11 and 12."
- REPLACE "It stays in the tracker and was not sent upstream." WITH "It stays in the tracker."

### Reader

1. This documents the December 2026 audits of the Qubes Admin API, Xen and firewall qubes. It adds an advisory about what a restricted GUI domain can see, supporting evidence for two GUI domain findings, and a report on disabling Xen's unused profiler.

2. On Qubes OS 4.3.2, users who explicitly restrict their GUI domain to read-only global permissions still expose other qubes' names and resource usage to it. A separate, already reported bug lets the GUI domain manage certain disposables assigned to dom0. The tests did not demonstrate access to their private data. The Xen review found no security impact.

3. The change adds five documentation pages covering the findings, evidence, limitations and upstream status. It describes an untested workaround for the metadata exposure and a tested Xen build configuration change. It doesn't change the installed Qubes software.

4. The authors want to preserve reproducible evidence without filing duplicate reports or sending maintainers low-priority findings that no user has reported. The advisory distinguishes the restricted GUI configuration from the default configuration, which grants full control by design.

5. Before merging, I'd ask:
   - Why does the audit introduction count two security issues when the results table says one was closed as intended behavior and no longer counts as a finding?
   - Can the advisory say “no private volume contents were read” rather than “It read no data of those qubes”? The metadata is itself data.
   - Why does the statistics proof introduce “The first 20 lines” but show only five?
   - Can the Xen headline qualify “behaves the same” to reflect the tested configurations? The patched build wasn't run on bare metal, and the regression counts differ for an explained reason.
   - Do all the evidence links resolve, and will `COUNCIL_MODELS` be replaced before publication?

6. I skimmed or would have skipped these sentences because they repeat information already given or interrupt the results:

   - “Both review passes rated this a bug, not a security issue.”
   - “The maintainers asked that reports from code analysis give way to problems that users have reported.”
   - “No second model family checked the Xen review.”
   - “Its one item is a hardening change without security impact, so it stays here.”
   - “This folder holds the two runs of 13 December 2026.”
   - “The first line (`0`) means qubesd succeeded.”
   - “The payload follows.”
   - “No new issue was filed.”
   - “This folder holds the patch, the probes and the logs of 13 December 2026.”
   - “Paths of the audit's own files were shortened.”
   - “The lines are otherwise as recorded.”
   - “No second model family verified this item.”
   - “It stays in the tracker.”

7. Yes, if it existed. I'd want to distinguish what was demonstrated on the shipped system from what was inferred from source, particularly for the workaround and the patched Xen build. I didn't see a collapsed “Testing and verification” section in the supplied text. The proof pages already expose that information directly.
