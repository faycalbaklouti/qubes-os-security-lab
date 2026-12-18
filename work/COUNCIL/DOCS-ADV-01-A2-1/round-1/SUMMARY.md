# Council DOCS-ADV-01-A2-1, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 06-MEDIUM-xen-netback-multiqueue-mcast-double-free-and-panics.md: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 30 s |
| reader 06-MEDIUM-xen-netback-multiqueue-mcast-double-free-and-panics.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 06-MEDIUM-xen-netback-multiqueue-mcast-double-free-and-panics.md

Cut text: `/srv/lanes/council/DOCS-ADV-01-A2-1/round-1/cut-06-MEDIUM-xen-netback-multiqueue-mcast-double-free-and-panics.md` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "For patch 16, the earlier “10,000 clean post-fix rounds” statement is withdrawn too." WITH "For patch 16, the “10,000 clean post-fix rounds” statement is withdrawn."

### Reader

1. A compromised qube can crash its net qube through a race in the Linux `xen-netback` driver. The advisory explains which kernel updates fix the race and distinguishes it from two related defects that have only been tested in harnesses.

2. On an affected Qubes OS 4.3.2 installation, a compromised guest can panic `sys-firewall` or `sys-net` if its virtual network interface offers at least two queues, as both do by default. Other qubes that depend on that net qube lose network access. The live test demonstrated a crash, not code execution or an escape to dom0.

3. The advisory directs users to install a fixed kernel and check which kernel their net qubes actually run. The multicast fix serializes updates to the shared address list. Separate fixes address the XDP headroom bounds and hash cache teardown. The advisory also withdraws an unsafe earlier patch and an incorrect workaround.

4. Each transmit queue can run independently, but all queues share the multicast list. Synchronizing updates protects that shared state while retaining lockless reads. The separate fixes matter because the QSB-129 packages address only the multicast race.

5. I would check three things before merging:
   - Does the opening instruction to update dom0 actually install a fixed kernel? The page says the stable repositories still carried affected versions on 18 December. Make that distinction explicit before telling users to restart.
   - Does the live result apply to the shipped QSB-129 fix or only to this repository's three patches tested together? The first evidence table leaves that ambiguous.
   - Did the harnesses exercise the actual driver source or a standalone model? The evidence sections describe them both ways. I would also check whether the XDP upstream status was revisited after 10 December.

6. I would have skipped these sentences:

   - “QSB-129 says the same.”
   - “The comments in the block say the same with the labels of this audit.”
   - “Nothing from this repository went to the Qubes or Linux security teams before it met full verification standards.”
   - “The file was renamed from `00d-CRITICAL` to `06-MEDIUM` on 12 December 2026.”
   - “Older versions of this page rated the first defect CRITICAL and the other two HIGH.”
   - “Two related findings were moved to folder 02 after the hostile review.”
   - “The functions and lines are listed in the fold "Code locations" under "Disassembly and test harnesses".”
   - “The analysis classifies the defects as Class A1 / Class C, with `PC_CONTROLLED = 0` before and after the fix.”
   - “The hostile verifier gave one verdict per defect.”
   - “It places all three in `01-in-qubes-threat-model-qsb`.”

7. There is no collapsed section called “Testing and verification” in the rendered text. I would open one if it identified exactly which fix was tested live. The visible before-and-after evidence already gives me the crash, completed workload and networking check. The remaining question is whether that evidence covers the kernel users are being told to install.
