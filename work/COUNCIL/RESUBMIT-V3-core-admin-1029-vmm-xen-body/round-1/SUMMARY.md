# Council RESUBMIT-V3-core-admin-1029-vmm-xen-body, round 1 (prose, QubesOS/qubes-vmm-xen), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-draft.md: openai/gpt-6.3-astra | 13 cuts applied, 0 not found | - | - | 50 s |
| reader body-draft.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 41 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-draft.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-1029-vmm-xen-body/round-1/cut-body-draft.md` (13 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Untrusted software in a running HVM whose guest drives the emulated network card controls only its own traffic, but after the user sets the qube's net qube to another qube or to none while it runs, that traffic keeps leaving through the old net qube." WITH "Untrusted software in a running HVM using the emulated network card controls only its own traffic, but that traffic still leaves through the old net qube after the user switches net qubes or selects none."
- REPLACE "I showed it on Qubes OS 4.3.2 with the issue's Linux reproducer: after `qvm-prefs test-hvm netvm net-b` exited 0, 20 of the guest's packets in 20 s still arrived in net-a and none in net-b, and with netvm set to none they kept arriving." WITH "The issue's Linux reproducer showed that traffic still reached the old net qube on Qubes OS 4.3.2 after switching net qubes or selecting none."
- REPLACE "An HVM with a stubdomain has two vifs per NIC: its own and the stubdomain's, which carries the emulated NIC's traffic. libxl creates the stubdomain's vif only when it starts the stubdomain, and the NIC hot-plug that libvirt does for qubesd on a net qube change updates only the guest's vif." WITH "The stubdomain's vif carries the emulated NIC's traffic. libxl creates it only at stubdomain startup. When qubesd changes the net qube through libvirt, NIC hot-plug updates only the guest's vif."
- REPLACE "With this patch, a hot-remove also removes the stubdomain's vif of the same devid before the guest's, and a hot-add gives the stubdomain the same copy of the NIC as at creation, replacing a vif an older toolstack left at that devid." WITH "On hot-remove, libxl removes the stubdomain's matching vif before the guest's. On hot-add, it copies the NIC to the stubdomain as at creation, replacing any vif an older toolstack left at that devid."
- REPLACE "If the stubdomain's add fails, the vifs the operation created are removed again and the error is returned." WITH "If the stubdomain's add fails, libxl removes the newly created vifs and returns the error."
- DELETE "Domain creation and destruction are unchanged; PV, PVH and HVMs without a stubdomain take the old path."
- REPLACE "This is the shape of libxl's PCI hot-plug, which already chains the guest's and the stubdomain's operations, and the proper fix asked for on QubesOS/qubes-core-admin#1029." WITH "This follows libxl's PCI hot-plug sequencing for the guest and stubdomain, as requested in QubesOS/qubes-core-admin#1029."
- REPLACE "Two consequences a reviewer should know: a running HVM whose stubdomain booted from the old image is cut off by a change of net qube until the qube restarts, and a MiniOS stubdomain cannot hot-plug, so there the old vif is removed and the new one stays unused until the qube restarts (not tested)." WITH "Changing net qubes cuts off an HVM running the old stubdomain image until the qube restarts. MiniOS stubdomains cannot hot-plug, so the old vif is removed and the new one stays unused until the qube restarts (not tested)."
- REPLACE "The patch is written for upstream Xen and applies to 4.22.0 and master without conflict, so it sits in the 600 band." WITH "The 600 band is for upstream Xen patches; this one applies cleanly to 4.22.0 and master."
- REPLACE "It carries no Signed-off-by, because I cannot certify the DCO under a pseudonym; a maintainer who takes it upstream needs to sign it off, as said on #1029." WITH "I cannot certify the DCO under a pseudonym, so the patch lacks a Signed-off-by. A maintainer taking it upstream must sign it off."
- REPLACE "Please check the rollback in `nic_add_undo()`, which I reviewed but could not make fail." WITH "Please review the untested rollback in `nic_add_undo()`."
- REPLACE "in four arms: stock, both changes, stock again, and this patch with the stock stubdomain image." WITH "in four runs: stock, both changes, stock again, and this patch with the stock stubdomain image."
- REPLACE "With this patch and the stock stubdomain image, the stubdomain's vif moved but nothing bridged it, so no packets arrived anywhere until the qube restarted." WITH "With this patch alone, the stock image didn't bridge the moved vif, so no packets arrived until the qube restarted."

### Reader

1. A running HVM that uses an emulated network card can keep sending traffic through its old net qube after the user changes or disables networking. This patch makes libxl update the stubdomain’s network interface alongside the guest’s. Switching networks without restarting also requires a companion change to the Linux stubdomain.

2. Users of HVMs with emulated networking, particularly Windows without the Qubes Windows Tools network driver, see the new setting in Qube Manager and `qvm-prefs` while traffic continues through the old net qube. They can mistakenly believe the qube is offline or that its traffic now goes through Whonix or a VPN.

3. On removal, libxl removes the stubdomain’s matching vif first. On addition, it creates the corresponding stubdomain vif, replacing any stale one at the same device ID. If that addition fails, it removes the newly created interfaces and reports the error.

4. The stubdomain’s vif carries the emulated NIC’s traffic, but libxl currently creates it only at startup. Updating it during hot-plug addresses that mismatch and follows the existing PCI hot-plug sequence.

5. I’d check whether `nic_add_undo()` leaves both domains in a consistent state after a failed add, and whether recovery works on the next attempt. I’d also ask for the actual companion PR link, the intended package rollout order, and confirmation that disconnecting until restart is acceptable for older images and MiniOS. Is the unsigned patch acceptable in the 600 band?

6. I would have skimmed these sentences:

   > The issue's Linux reproducer showed that traffic still reached the old net qube on Qubes OS 4.3.2 after switching net qubes or selecting none.

   > Changing net qubes cuts off an HVM running the old stubdomain image until the qube restarts.

   > A maintainer taking it upstream must sign it off.

7. Yes. The trace summaries describe which vif exists and where it connects. I’d open the testing section to see whether actual traffic reached the intended net qube after switching, stopped after selecting none, and continued working normally with a PV driver.
