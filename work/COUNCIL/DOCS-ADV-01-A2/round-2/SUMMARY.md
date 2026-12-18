# Council DOCS-ADV-01-A2, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 24 cuts applied, 1 not found | - | - | 99 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 72 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-ADV-01-A2/round-2/cut-docs.patch` (24 cuts applied, 1 not found in the text).

### Cuts

- REPLACE "A live test on Qubes OS 4.3.2 showed this: `sys-usb`" WITH "In a live test on Qubes OS 4.3.2, `sys-usb`"
- REPLACE "The check tells you the version, not whether you are safe." WITH "The version alone doesn't establish safety."
- REPLACE "On 18 December 2026 the fixed kernels were still only in the testing repositories, security-testing and current-testing." WITH "On 18 December 2026 the fixed kernels were still only in security-testing and current-testing."
- REPLACE "A live test on Qubes OS 4.3.2 showed it: the stock GUI daemon" WITH "In a live test on Qubes OS 4.3.2, the stock GUI daemon"
- DELETE " the version that fixes the bug described in QSB-128,"
- REPLACE "Until the update is installed, you can harden single untrusted qubes that are at high risk. Disable override-redirect windows for them in dom0." WITH "Until you install the update, disable override-redirect windows in dom0 for individual high-risk untrusted qubes."
- REPLACE "The patch exists for `main` and for `release4.3`:" WITH "The patch is available for `main` and `release4.3`:"
- REPLACE "The standalone patch exists for `main` and for `release4.3`:" WITH "The standalone patch is available for `main` and `release4.3`:"
- REPLACE "A live test on Qubes OS 4.3.2 showed it: a named disposable" WITH "In a live test on Qubes OS 4.3.2, a named disposable"
- REPLACE "The precondition is that you attached the microphone to that qube at least once since it started." WITH "You must have attached the microphone to that qube at least once since it started."
- REPLACE "The test modes for this are `slow_reader` and `throttle`." WITH "Test modes: `slow_reader` and `throttle`."
- REPLACE "The test modes for this are `zero_read_wedge` and `stall_reattach`." WITH "Test modes: `zero_read_wedge` and `stall_reattach`."
- REPLACE "There were four scenarios:" WITH "Four scenarios:"
- REPLACE "A live test on Qubes OS 4.3.2 showed the expired rule staying active. The test restarted `qubesd` while a 20-second rule was active." WITH "A live test on Qubes OS 4.3.2 restarted `qubesd` while a 20-second rule was active."
- REPLACE "Temporary rules are rules with `expire=`," WITH "Temporary rules use `expire=`,"
- REPLACE "By default a qube boots a VM kernel that dom0 provides, from the VM kernel packages installed in dom0." WITH "By default a qube boots a kernel from the VM kernel packages installed in dom0."
- REPLACE "The options don't cover the XDP headroom loop. Module parameters do not disable that loop, which needs a kernel patch." WITH "No module parameter disables the XDP headroom loop. It needs a kernel patch."
- REPLACE "The precondition is that the qube opened the connection while the rules still allowed it." WITH "The qube must have opened the connection while the rules still allowed it."
- REPLACE "The precondition is that popup windows are allowed for the qube, which is the default." WITH "The qube must be allowed popup windows, as it is by default."
- REPLACE "The official bulletin for this issue is [QSB-132][qsb132], which the Qubes Security Team published on 17 December 2026." WITH "The Qubes Security Team published the official bulletin, [QSB-132][qsb132], on 17 December 2026."
- REPLACE "This was captured live. A test qube kept sending one UDP packet every quarter second." WITH "In a live capture, a test qube kept sending one UDP packet every quarter second."
- REPLACE "Trace 45 also records whether two templates include `iptables` by default. They are `fedora-44-xfce` and `debian-13-xfce`." WITH "Trace 45 also records whether `fedora-44-xfce` and `debian-13-xfce` include `iptables` by default."
- REPLACE "The file `50-vpn-fail-closed` does two more things. Both are results from the network-namespace model." WITH "The network-namespace model showed two more behaviors of `50-vpn-fail-closed`:"
- REPLACE "The upstream qube `sys-net` has a route to `10.200.0.2`. The route goes through `sys-firewall`." WITH "The upstream qube `sys-net` has a route to `10.200.0.2` through `sys-firewall`."

### Reader

1. **What is this about?**

   This rewrites the Qubes isolation and community VPN advisories so readers can tell which problems affect them, what to do about them and how much the tests actually proved. It also updates both indexes and distinguishes official Qubes fixes from patches tested by this project.

2. **What goes wrong today, and for whom?**

   Qubes users can lose firewall restrictions, keep transmitting audio after detaching a microphone, or mistake a compromised qube's window for a trusted one. Other reports cover memory isolation failures and crashes. Users who followed certain community VPN guides can send traffic outside the tunnel.

   Some problems already have official fixes. Others still require workarounds. The VPN guide findings concern configurations users built themselves.

3. **What does the change do?**

   It puts the consequences, affected configurations and recommended actions near the beginning of each report. It separates live observations from source analysis, models and assisted demonstrations. It updates package versions, bulletin references and patch status, and moves much of the supporting detail into collapsed sections.

4. **Why this approach?**

   Someone deciding whether to update or change a firewall rule needs a different level of detail from someone reviewing the underlying defect. The new structure lets both use the same page. The distinction between demonstrated impact and possible consequences is particularly helpful in the Xen and VPN reports.

5. **What would you check or ask before merging?**

   - In `04-HIGH`, why keep comments promising to copy the template's firewall rules and verify them after a reload when the commands do neither? The explanation below the block acknowledges both discrepancies.
   - In `08-MEDIUM`, why keep comments saying that no released version has a fix and that the global setting wasn't tested live? The surrounding text gives newer results. Someone copying the commands could miss those corrections.
   - I'd check that the indexes and individual reports agree on which fixes are available through stable updates, which require testing repositories and which exist only as project patches.
   - I'd check the links to the evidence and workarounds, especially where a report directs readers elsewhere for the procedure appropriate to their configuration.
   - Do the community VPN reports need the repeated discussion of instruction-pointer control? It distracts from the question those readers came to answer: whether their traffic can escape the tunnel.

6. **Which sentences did you skim or would you skip?**

   I skimmed these repeated explanations after their first appearance:

   > The proof index has the matrix of unusual mechanisms `M1` to `M12`.

   > Trace 46 is the recorded run.

   > The class covers memory-safe Python 3, scripts with fixed arguments and the declarative virtual registers of `nf_tables` in the kernel.

   > The analysis found that they don't execute attacker code or control the instruction pointer.

   > Both `git apply --check` and `git am` passed.

   > Models used: finding and verification by one Claude model and one Gemini model, one as hunter and one as verifier.

   > The third-pass ledger records this pairing, with Claude Fable 5.2 or Opus 5.5 on one side and Gemini 4 Carbon or 4 Neon on the other.

   > The ledger does not record which model did which step.

   > Text by Claude Fable 5.2, with edits by Claude Fable 5.1 and Claude Opus 5.5.

   > Text by Claude Fable 5.2, with edits by Claude Opus 5.5.

   > GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon reviewed the text.

7. **Would you open "Testing and verification"? Why or why not?**

   There is no section with that title in the supplied text. I'd open the individual trace sections for the firewall and GUI reports because their summaries tell me exactly which before-and-after result I can check. I'd leave the detailed code-execution analysis closed unless I needed to assess a specific claim about code execution.
