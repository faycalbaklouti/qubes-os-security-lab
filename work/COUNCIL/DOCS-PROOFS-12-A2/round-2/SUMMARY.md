# Council DOCS-PROOFS-12-A2, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 35 cuts applied, 0 not found | - | - | 118 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 50 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOFS-12-A2/round-2/cut-docs.patch` (35 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Table B repeats the two key steps of the formula in containers, on the Fedora releases of the formulas' own templates and on Fedora 44." WITH "Table B repeats both steps in containers on the formulas' Fedora releases and Fedora 44."
- REPLACE "The columns are the Fedora releases: Fedora 42 with rpm 4.20.1, Fedora 43 with rpm 6.0.2 and Fedora 44 with rpm 6.0.2. In the table, ok means that gh 2.107.0 installed." WITH "Fedora 42 uses rpm 4.20.1, Fedora 43 and 44 use rpm 6.0.2. An ok means gh 2.107.0 installed."
- REPLACE "The wrapper scripts show the scratch folder of the test host as `/work`." WITH "The wrappers call the test host's scratch directory `/work`."
- REPLACE "The PR changes `gh.asc` and the `gpgkey` line of `gh-cli.repo` in both formulas, the same way." WITH "Both formulas get the same `gh.asc` and `gpgkey` change in `gh-cli.repo`."
- REPLACE "In the logs, the three throwaway qubes carry this run's own names, ending in `-git`, `-fc` and `-deb`." WITH "The three throwaway qube names in the logs end in `-git`, `-fc` and `-deb`."
- REPLACE "That run tested the PR's first version of the fix. That version gave the logging line `</dev/null` as input instead of dropping its `cat`." WITH "The first version tested there gave the logging line `</dev/null` as input instead of dropping its `cat`."
- REPLACE "With the 3-line patch in `git/qubes.Git`, `qubes.Git` requires the repository name on stdin to match `QREXEC_SERVICE_ARGUMENT`." WITH "The 3-line patch in `git/qubes.Git` requires the repository name on stdin to match `QREXEC_SERVICE_ARGUMENT`."
- REPLACE "That separate client-script issue is untouched by this server patch." WITH "This server patch doesn't fix the client issue."
- REPLACE "A program writing to a v4l2loopback device can queue a buffer that claims to hold 64 MiB, and the next read then crashes the reading process." WITH "A v4l2loopback writer can queue a buffer claiming 64 MiB and crash the reader on its next read."
- REPLACE "Each module variant was built and installed in the guest via" WITH "Each module was built and installed in the guest with"
- REPLACE "Both patches were built the way the project ships them, and the resulting templates were run on a bare-metal Qubes OS 4.3.2 machine." WITH "Both patches were built as shipped and the templates run on bare-metal Qubes OS 4.3.2."
- REPLACE "The test changes two statements of the mail and finds one bug in patch 1/2:" WITH "The test corrects two claims in the mail and finds a bug in patch 1/2:"
- REPLACE "Patch 1/2 v2 and script `07` v2 fix this, and both are tested below." WITH "Patch 1/2 v2 and script `07` v2 fixed this in the tests below."
- REPLACE "The `/home` flags were already present on the stock template. The upstream Qubes mount scripts add them, so the fstab change only matters if those scripts aren't used." WITH "Upstream Qubes mount scripts already set the `/home` flags on stock, so the fstab change matters only without those scripts."
- REPLACE "There were three builds: stock builder + stock packages, sent patch 1/2 + patch 2/2, and patch 1/2 v2 + patch 2/2." WITH "The three builds are listed under Template RPMs."
- REPLACE "Nine Xen patches were each tested against the same build without the patch, and the stock build failed every test while the patched build passed." WITH "For each of nine Xen patches, the same build failed the test without the patch and passed with it."
- DELETE "By 18 Dec the nine patches stood like this:"
- REPLACE "The whole sequence (XS_SET_TARGET, XS_RELEASE, XS_INTRODUCE) came from real libxl with a real Linux stubdomain, on a real Xen host." WITH "On a live Xen host, libxl issued XS_SET_TARGET, XS_RELEASE and XS_INTRODUCE with a real Linux stubdomain."
- REPLACE "Nothing in the sent mail is contradicted, and the test found one more effect of bug 1 that the mail does not mention" WITH "The test contradicted nothing in the mail and found one additional effect of bug 1"
- REPLACE "Evidence tier: live (real Xen hypervisor and real xenstored daemon under ASan, in a nested KVM VM). Not Qubes OS. Not tested without ASan." WITH "Live Xen with xenstored under ASan in a nested KVM VM. No Qubes OS or non-ASan run."
- REPLACE "Patch 1 alone gave SUCCESS in `write`, no ASan report in `read-destroy`, and cleaned the guest up after its poweroff. Patch 2 alone gave SUCCESS in `write`, but `read-destroy` still hit the use-after-free READ, and the poweroff was never noticed." WITH "Each patch alone passed `write`. Only patch 1 alone avoided the `read-destroy` ASan report and cleaned up the guest after poweroff."
- DELETE "Only the `CONFIG_DEBUG=y` build was run."
- REPLACE "They are recorded in the tracker only and not submitted as upstream Qubes PRs. They are non-security findings from code analysis with no user report, and Qubes OS maintainers asked on qubes-devel that such findings come after the issues users have reported." WITH "These non-security findings have no user report, so they stay in the tracker without Qubes PRs. On qubes-devel, Qubes maintainers asked to prioritize user reports over such code findings."
- REPLACE "The last three checks ran live on the nested Xen builds `patched-all-debugn` and `patched-all-debugy` (nested KVM QEMU), whose logs are" WITH "The last three checks ran live on `patched-all-debugn` and `patched-all-debugy` under nested KVM QEMU. Logs:"
- REPLACE "Both live builds of stock `staging` (`fd1959f`), `CONFIG_DEBUG=n` and `CONFIG_DEBUG=y`, and both builds with `fix.patch` only, gave these results:" WITH "Live results for stock `staging` (`fd1959f`) and `fix.patch` alone, each with `CONFIG_DEBUG=n` and `CONFIG_DEBUG=y`:"
- REPLACE "The team acknowledged it privately the same day, and no advisory or fix is public yet" WITH "The team acknowledged it privately that day. No advisory or fix is public yet"
- REPLACE "The test prints `XL_MONITOR_STATUS=DEAD_CRASHED` for arms 1 and 3, and `XL_MONITOR_STATUS=ALIVE (pid=4404)` for arm 2." WITH "Arms 1 and 3 print `XL_MONITOR_STATUS=DEAD_CRASHED`; arm 2 prints `XL_MONITOR_STATUS=ALIVE (pid=4404)`."
- REPLACE "That default Qubes OS 4.3.2 can't reach the path was checked with" WITH "The default Qubes OS 4.3.2 reachability check used"
- REPLACE "The release build doesn't print the stubdomain's console output, so only its total run time was recorded." WITH "The release build omits stubdomain console output, so only total run time was recorded."
- REPLACE "The effect on the host CPU is in two other records:" WITH "Two other records show the host CPU effect:"
- DELETE "The live far-future timers ran pinned solo on CPU 1, and on stock they overflow `stime2tsc()`."
- REPLACE "Both were shown live on nested Xen `staging`, and with the patch both runs complete." WITH "Both ran live on nested Xen `staging` and completed with the patch."
- REPLACE "Normal 5 ms periodic STIMER delivery, before and after the edge cases. Stock: 5/5 interrupts delivered (pre-crash). Patched: 5/5 interrupts delivered before and after edge cases." WITH "Normal 5 ms periodic STIMER delivery. Stock: 5/5 interrupts before the crash. Patched: 5/5 before and after the edge cases."
- REPLACE "This was shown by running the driver's own receive, parse and checksum functions, extracted verbatim, under ASan/UBSan. It was not run as a loaded `xenvif.sys` in a Windows guest." WITH "The tests ran the driver's receive, parse and checksum functions verbatim under ASan/UBSan, without loading `xenvif.sys` in a Windows guest."
- DELETE "LRO on is the default."

### Reader

1. This rewrites 15 proof pages covering Shaker, v4l2loopback, the Devuan template, Xen and the Windows PV network driver. It puts the observed failures and test results first, explains the limits of the evidence and adds the status of upstream reports and patches.

2. Readers trying to assess a finding often have to work through implementation details, environment descriptions and wide tables before finding the result. Some older records also leave readers unsure whether the tested patch matches the current submission. The text doesn't explicitly state that these are the reasons for the rewrite.

3. It replaces long technical headings with descriptions of what breaks, shortens comparison tables, moves detailed results into adjacent paragraphs and links earlier tests to later records. It also corrects some claims, distinguishes live tests from other evidence and updates the AI disclosures. No implementation changes are included.

4. Not stated. The apparent reason is to let readers judge the impact and strength of the evidence quickly while keeping the commands, logs and limitations available.

5. I'd check these points before merging:

   - The Xen staging introduction says all nine failures occurred on the same build without the patch, but the ninth failure came from a userspace ASan test. The opening claim should reflect that distinction.
   - The xenstored results say `control` uses no stub and no target. The section describing scripted tests includes `control` among the cases with a scripted target and a stand-in stub. Which is correct?
   - The HPET page makes a categorical claim about release builds, then says no release build was tested. Is that conclusion based solely on source inspection?
   - The Windows driver title implies that unwritten memory reached NDIS. The tests used extracted functions and mocked callbacks. Does the evidence establish delivery to NDIS or only that the driver queued the data?
   - The PoD page reports precise performance ratios with host KSM enabled. I'd check whether the measurements support those ratios and whether the converted timings match the recorded clock frequency.
   - I'd verify the new upstream status statements, links, patch hashes and commit equivalences against their cited records. I'd also check that the shortened tables haven't hidden any unsuccessful runs or changed what counts as a pass.

6. I would have skipped these sentences, quoting repeated ones once:

   - “Table B repeats both steps in containers on the formulas' Fedora releases and Fedora 44.”
   - “The wrappers call the test host's scratch directory `/work`.”
   - “The three builds are listed under Template RPMs.”
   - “The test contradicted nothing in the mail and found one additional effect of bug 1 (see [Extra finding](#extra-finding-not-in-the-sent-mail)).”
   - “Those runs are not included.”
   - “The patch balances both paths.”
   - “No result here depends on timing or memory.”
   - “The archive shows no reply on 18 Dec 2026.”
   - “Models used: the table above gives the model of each step of the PR, and this page's text was rewritten on 18 Dec by Claude Opus 5.5 with text review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There is no collapsed section titled “Testing and verification” in the supplied text. These pages are themselves the verification records. I'd open the collapsed xenstored traces to resolve the discrepancy about the control case, and consult the raw logs where a summary makes a stronger claim than the stated test scope supports.
