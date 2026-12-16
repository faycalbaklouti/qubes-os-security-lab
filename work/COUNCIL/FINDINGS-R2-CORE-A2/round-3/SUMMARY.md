# Council FINDINGS-R2-CORE-A2, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-pages.patch: openai/gpt-6.3-astra | 20 cuts applied, 0 not found | - | - | 57 s |
| reader docs-pages.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 45 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-pages.patch

Cut text: `/srv/lanes/council/FINDINGS-R2-CORE-A2/round-3/cut-docs-pages.patch` (20 cuts applied, 0 not found in the text).

### Cuts

- DELETE "The grounds above are stated as on every page in this folder."
- REPLACE "See the [proof folder][proof] for the scripts and logs, and the [audit notes][notes] for the other findings." WITH "[Scripts and logs][proof] · [Other audit findings][notes]"
- DELETE "On 4.3, neither remaining call filters results. On `main`, the volume list is still unfiltered."
- REPLACE "The documentation promises nothing about what a read-only GUI domain may learn." WITH "The documentation doesn't specify what a read-only GUI domain may learn."
- REPLACE "The links point at qubes-core-admin `release4.3` at `d092db8b` (4.3.55) unless they say `main`." WITH "Unless marked `main`, links refer to qubes-core-admin `release4.3` at `d092db8b` (4.3.55)."
- REPLACE "A dom0 built from `main`. Only the two source files were reviewed." WITH "A dom0 built from `main`. Only two source files were reviewed."
- REPLACE "The Xen review found no security issue and one build hardening item." WITH "The Xen review found one hardening opportunity and no security issue."
- REPLACE "For the firewall qube work, see the [firewall qube audit][p11352]." WITH "See the [firewall qube audit][p11352]."
- REPLACE "Tag, as filed or as rated here" WITH "Tag (filed or assessed here)"
- REPLACE "The other dom0 packages in the lab:" WITH "Other dom0 packages:"
- REPLACE "The 20 `admin.Events` entries naming out-of-scope qubes fall into three groups." WITH "The 20 out-of-scope `admin.Events` entries fall into three groups."
- REPLACE "The verdict for `main` rests on reading" WITH "The assessment of `main` is based on"
- REPLACE "The logs use role names for the test qubes and shortened paths for the audit's own files, and are otherwise as recorded." WITH "The logs are unchanged except for test qube names replaced by roles and shortened audit file paths."
- REPLACE "at the time of the 13 December 2026 run, so nothing new was filed." WITH "during the 13 December 2026 run, so nothing new was filed."
- REPLACE "The run adds what the issue doesn't show:" WITH "The run also showed:"
- REPLACE "dom0 created a named disposable from that template and listed its tags, before and after a restart of qubesd:" WITH "dom0 created a named disposable from that template and listed its tags before and after restarting qubesd:"
- REPLACE "The missing marker wasn't investigated because the issue and fix were already open." WITH "The issue and fix were already open, so the missing marker wasn't investigated."
- REPLACE "Qubes never uses xenoprof, the old profiler that its Xen 4.19.6 build includes." WITH "Qubes builds Xen 4.19.6 with xenoprof but never uses it."
- REPLACE "The patched build was not made with the Qubes RPM build." WITH "The patched build didn't use the Qubes RPM process."
- REPLACE "Runs 11 and 12 are omitted. Two incorrect gate expectations were corrected before run 13 without changing any result." WITH "Runs 11 and 12 are omitted. Correcting two gate expectations before run 13 changed no results."

### Reader

1. This documents three Qubes OS 4.3.2 audits covering the Admin API, Xen and firewall qubes. It adds an advisory about a restricted GUI domain seeing other qubes' activity, supporting evidence for that finding and an existing disposable-tag issue, and the results of testing Xen without its unused profiler.

2. Users who deliberately restrict their GUI domain to read-only global permissions may still expose the names and activity of qubes it doesn't manage. The default configuration already grants full control. The disposable-tag issue separately allows access beyond the intended scope, although the test did not demonstrate a private volume transfer. The Xen review found no security impact.

3. The change adds five documentation pages. It records the findings, distinguishes confirmed results from rejected claims, describes an untested workaround and links the evidence. It also documents a proposed Xen configuration change. It doesn't change the installed Qubes software.

4. The audit notes explain why some findings stay in the tracker: maintainers requested priority for problems users reported, one finding was already reported, and another was closed as intended behavior. The Xen proposal removes functionality Qubes doesn't use. The GUI workaround blocks the two affected services at the cost of losing legitimate functionality.

5. I'd ask why advisory 89 opens with “Security grounds” but classifies the finding as `bug:low`. The distinction between read-only access and access limited to particular qubes matters here, especially since the documentation doesn't specify what the caller may learn. I'd also check that the workaround's predicted effects are clearly distinguished from observed results, that the linked evidence is available, and that the audit summary doesn't describe the two Xen test runs as identical when their counts differ.

6. I'd have skimmed these sentences on a first pass:

   - “The default Admin API policy groups services into four files by scope and write access ([`generate-admin-policy`][gen]).”
   - “The Xen tree was compared with `stable-4.19` at `43da705865` and `staging` at `fd1959f8f6` (12 December).”
   - “Other dom0 packages: `qubes-core-qrexec-dom0` 4.3.15-1, `qubes-core-admin-client` 4.3.36-1, `salt` 3007.15-2.”
   - “The Admin API audit ran on a private Qubes OS 4.3.2 system in KVM, with KSM on at the host; its verification pass ran on a bare-metal Qubes OS 4.3.2 system with KSM off and on a second private system.”
   - “The Xen review ran its probes on a private system in KVM (KSM on at the host) and on a bare-metal system (KSM off).”
   - “`old-test-1` to `old-test-6` are halted qubes that earlier tests left in the lab image.”
   - “dom0 created the domains with `xl create` and destroyed them after each test.”
   - “Every log ends with `leftover ... domains: 0`.”

7. There's no collapsed “Testing and verification” section in the supplied text. I'd open the linked evidence for the GUI-domain finding and the Xen comparison because those are where the distinction between demonstrated behavior and source-based conclusions matters most.
