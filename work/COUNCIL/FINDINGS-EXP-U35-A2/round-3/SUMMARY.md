# Council FINDINGS-EXP-U35-A2, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 21 cuts applied, 0 not found | - | - | 64 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 43 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U35-A2/round-3/cut-docs-prose.patch` (21 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The QEMU details come from reading its source." WITH "The QEMU details come from source review."
- REPLACE "A number above 0 means yes." WITH "A positive count means yes."
- REPLACE "Each command ran as written on the systems in the [check record][checks]." WITH "Each command ran as written on the [listed systems][checks]."
- REPLACE "The audit of the VirtIO-GPU stack that is planned for Qubes OS found one security issue, in upstream virglrenderer." WITH "The audit found one security issue in the VirtIO-GPU stack planned for Qubes OS, in upstream virglrenderer."
- REPLACE "The fix for the security issue was mailed to the virglrenderer developers on 16 December 2026." WITH "The virglrenderer developers were mailed the security fix on 16 December 2026."
- REPLACE "Only QEMU was checked, so only QEMU is named." WITH "Only QEMU was checked and is named."
- REPLACE "The original figures came from a host with KSM on. KSM skews memory accounting, so the pages report growth without figures." WITH "The host had KSM on, which skews memory accounting, so the pages report growth without figures."
- REPLACE "Two fuzz targets ran 11 campaigns, 27.7 core-hours and 172,389,526 executions in all." WITH "Two fuzz targets ran 11 campaigns totaling 27.7 core-hours and 172,389,526 executions."
- REPLACE "The audit recorded the heads at 06:38, 09:49 and 13:44 UTC on 14 December. None moved during the audit" WITH "The heads were unchanged at all three checks on 14 December: 06:38, 09:49 and 13:44 UTC"
- REPLACE "With the fix reverted, each mode behaves as on the unmodified server." WITH "Reverting the fix restores each mode's original behavior."
- REPLACE "The verification session record supplied the full script." WITH "The full script came from the verification session record."
- REPLACE "With the fixes reverted, each run behaves as on the unmodified crate." WITH "Reverting the fixes restores each run's original behavior."
- REPLACE "Every run was a harness run, on a build host without Xen or a GPU, on 14 December 2026, with KSM on." WITH "All harness runs used a build host without Xen or a GPU on 14 December 2026, with KSM on."
- REPLACE "The fuzzer found all three on its own." WITH "The fuzzer independently found all three."
- DELETE "Main fixes both."
- REPLACE "The same log shows why the command calls `/sbin/ldconfig`:" WITH "The log explains the full path to `/sbin/ldconfig`:"
- REPLACE "It counts the name alone. Check that the option is on." WITH "It counts names only. Check that the option is on."
- REPLACE "Every run was a harness run, on a build host without a GPU, on 14 December 2026, with KSM on." WITH "All harness runs used a build host without a GPU on 14 December 2026, with KSM on."
- REPLACE "The reviewed fix and its tests are in its own [proof folder]" WITH "The [proof folder] contains the reviewed fix and tests"
- REPLACE "The logs are unchanged apart from these replacements:" WITH "The only replacements in the logs were:"
- REPLACE "The files are unchanged apart from these replacements:" WITH "The only replacements in the files were:"

### Reader

1. This documents an audit of the VirtIO-GPU stack planned for Qubes OS. It found one guest-to-host memory corruption issue in virglrenderer, five other bugs and two fixes missing from the latest release. Qubes OS doesn't ship the affected stack.

2. A malicious guest can unmap or overwrite adjacent memory in its VMM when the host uses an AMD GPU, an affected virglrenderer build and the optional amdgpu native context. The audit demonstrated both effects in a harness with mocked GPU libraries. It didn't demonstrate them in QEMU or on an actual GPU.

3. This change adds an advisory, audit notes and supporting evidence. It documents exposure checks, workarounds and a proposed upstream fix that rejects mismatched buffer and blob sizes. The other findings have separate records explaining their impact and verification.

4. The proposed fix follows the size checks already used by the msm and asahi renderers and frees the object removed from the lookup table. The advisory rates the issue medium because it requires an uncommon configuration. The other findings stay in the tracker because they're unavailable in deployed Qubes systems, limited to denial of service or already fixed upstream.

5. Before merging, I'd check four things:
   - Does the evidence support the categorical statement that no Qubes OS release is affected, given that the December 18 package check excluded `rdevel`?
   - Can the advisory distinguish an affected library from a locally patched one? The exposure proof says the diagnostic string survives the fix.
   - Can another reviewer reproduce the relevant harness results despite the missing build commands for target 2?
   - The sentence beginning “The [proof folder] contains the reviewed fix and tests” in the NULL dereference proof has malformed Markdown. Does that link render correctly?

6. I skimmed these sentences, which mostly repeat information available elsewhere:

   > This isn't a Qubes Security Bulletin, and the rating is this tracker's.

   > Nothing on this page is a Qubes Security Bulletin.

   > The heads were unchanged at all three checks on 14 December: 06:38, 09:49 and 13:44 UTC ([first](logs/heads-first.txt), [second](logs/heads-second.txt), [last](logs/heads-end-of-audit.txt)).

   > The logs are unchanged apart from these replacements: host names became "lab host", working folders of the audit became `<work>`, and the names of the audit and of its verification pass became "audit" and "verifier".

   > The [audit notes](../../docs/audits/exp-u35-2026-12-14.md) cover the other findings.

   > Written with AI assistance.

7. Yes. I'd want to distinguish the demonstrated memory corruption from the conclusions drawn from QEMU source review and check that legitimate buffer sizes still work after the fix. There is no collapsed “Testing and verification” section in the supplied text, so I'd follow the advisory's evidence and proof links instead.
