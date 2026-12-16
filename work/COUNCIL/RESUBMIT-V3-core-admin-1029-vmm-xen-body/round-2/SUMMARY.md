# Council RESUBMIT-V3-core-admin-1029-vmm-xen-body, round 2 (prose, QubesOS/qubes-vmm-xen), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 47 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 20 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 45 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-1029-vmm-xen-body/round-2/cut-body.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The issue's Linux reproducer showed that traffic still reached the old net qube on Qubes OS 4.3.2 after switching net qubes or selecting none." WITH "The issue's Linux reproducer showed both failures on Qubes OS 4.3.2."
- REPLACE "The stubdomain's vif carries the traffic of the emulated NIC. libxl creates it only at stubdomain startup." WITH "libxl creates the stubdomain's vif, which carries the emulated NIC's traffic, only at startup."
- REPLACE "When qubesd changes the net qube through libvirt, NIC hot-plug updates only the guest's vif." WITH "When qubesd changes the net qube through libvirt, only the guest's vif changes."
- REPLACE "PCI hot-plug in libxl already chains the guest and stubdomain operations this way." WITH "This follows libxl's PCI hot-plug sequence for the guest and stubdomain."
- REPLACE "With this patch alone, a change of net qube cuts the emulated NIC off instead of leaving it on the old net qube. Changing net qubes cuts off an HVM running the old stubdomain image until the qube restarts." WITH "With this patch alone, changing net qubes cuts off the emulated NIC until the qube restarts if the stubdomain is running the old image."
- REPLACE "0631 sits in the 600 band for upstreamable patches and applies to Xen 4.22.0 and master without conflict." WITH "0631 is in the upstreamable 600 band and applies cleanly to Xen 4.22.0 and master."
- REPLACE "I cannot certify the DCO under a pseudonym, so the patch lacks a Signed-off-by. A maintainer taking it upstream must sign it off." WITH "I cannot certify the DCO under a pseudonym, so a maintainer must add the missing Signed-off-by to take it upstream."
- REPLACE "Please review the untested rollback in `nic_add_undo()`." WITH "Please review rollback in `nic_add_undo()`."
- REPLACE "and on a second run of the stock packages 20 packets arrived in net-a." WITH "and the repeat stock run delivered 20 packets to net-a."
- DELETE " (libxl logs "stubdomain already has vif 0, replacing it")"

### Reader

1. Changing or disconnecting a running HVM's net qube leaves its emulated network card connected to the old network. This patch makes libxl update the stubdomain's network interface alongside the guest's. A companion change to the Linux stubdomain image is needed to restore connectivity on the new network.

2. Users of HVMS with emulated networking, especially Windows guests without the Qubes Windows Tools network driver, can still send traffic through the old net qube even though Qube Manager and `qvm-prefs` show the new setting. This defeats a disconnect or a switch to Whonix or a VPN until the guest restarts.

3. On removal, libxl removes the stubdomain's matching vif first. On addition, it replaces any stale vif at the same device ID and copies the new NIC to the stubdomain. If that fails, it attempts to undo the additions and reports the error.

4. Libxl already creates the stubdomain's vif at startup, but its hot-plug path only updates the guest's vif. The change follows the existing PCI hot-plug sequence for handling both domains.

5. I'd check whether `nic_add_undo()` removes only interfaces created by the failed operation, what happens if cleanup itself fails, and whether a failed switch leaves the displayed network setting accurate. I'd also want the actual companion PR link in place of `STUBDOM_PR_URL`, an upgrade plan for older stubdomain images, and confirmation of the untested MiniOS behavior.

6. I would have skimmed these sentences:

   > Users reported it in QubesOS/qubes-issues#6829.

   > marmarek asked for this fix on QubesOS/qubes-core-admin#1029.

   > 0631 is in the upstreamable 600 band and applies cleanly to Xen 4.22.0 and master.

   > Written with AI assistance: Claude Fable 5.1 wrote the patch and the test scripts, Claude Fable 5.1 and Claude Opus 5.5 wrote this text, GPT 6.3 Astra reviewed the patch and trimmed the text, the packages were built and tested by the scripts on a bare-metal Qubes OS 4.3.2 host, and nothing was checked by hand.

7. Yes. The trace summaries tell me where the interfaces ended up. I'd open the section to see whether the tests also verified actual traffic, covered the failure and rollback paths, and exercised this patch with the old stubdomain image.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-1029-vmm-xen-body/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This is about keeping the stubdomain's virtual network interface in sync with NIC hotplug. The title marks it as a medium-priority security fix.

2. Not stated.

3. It adds the stubdomain's vif when a NIC is attached and removes it when the NIC is detached.

4. Not stated.

5. What security boundary is affected, under what conditions, and how was the impact demonstrated? I'd also check that repeated attach and detach operations leave the stubdomain's interfaces in the expected state.

6. None. Only the title was visible.

7. Yes. I'd want to see the security impact before the fix and the results after it. No “Testing and verification” section was visible in the supplied text.
