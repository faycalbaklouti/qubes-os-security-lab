# Council RESUBMIT-V3-core-admin-1029-stubdom-body, round 1 (prose, QubesOS/qubes-vmm-xen-stubdom-linux), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-draft.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 35 s |
| reader body-draft.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-draft.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-1029-stubdom-body/round-1/cut-body-draft.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "controls only its own traffic, and that is enough to get past the user's choice of net qube:" WITH "can bypass the user's choice of net qube by controlling only its own traffic:"
- REPLACE "after the netvm is changed while the qube runs, the traffic keeps leaving through the old net qube while `qvm-prefs` shows the new one." WITH "after a live netvm change, traffic still leaves through the old net qube while `qvm-prefs` shows the new one."
- REPLACE "The stubdomain bridges its vif (`eth0`) into `br0` once, at boot, so a vif the toolstack adds later stays unused." WITH "The stubdomain bridges its vif (`eth0`) into `br0` only at boot, leaving later vifs unused."
- REPLACE "For that, `mdev` runs in the standard image too, not only in the full one; an HVM without audio and without `stubdom-qrexec` uses the standard image." WITH "`mdev` now runs in both images, including the standard one used by HV​​Ms without audio or `stubdom-qrexec`."
- REPLACE "When no emulated NIC needs the uplink, because the guest's PV driver unplugged it at boot or the qube started without a net qube, the new vif is dropped the way `qemu-ifdown` drops it on unplug;" WITH "If the guest's PV driver unplugged the emulated NIC at boot or the qube started without a net qube, the handler drops the new vif as `qemu-ifdown` does on unplug;"
- REPLACE "The boot-time and the hotplug path share one script, which acts only on the vif of `nic0`, and the image stays BusyBox-only with the applets it has." WITH "Boot and hotplug share one script that handles only the vif of `nic0` and uses only existing BusyBox applets."
- REPLACE "This needs VMMXEN_PR_URL, which adds a vif to the stubdomain on every change of net qube; without it nothing adds a vif after boot and this change does nothing." WITH "VMMXEN_PR_URL is required to add a stubdomain vif on each change of net qube; otherwise the handler never runs after boot."
- DELETE "Two things to know beyond the symptom."
- REPLACE "The DHCP server keeps serving the gateway address the qube started with, and the guest keeps using it:" WITH "The DHCP server still offers the original gateway address and the guest keeps using it:"
- REPLACE "A running HVM whose stubdomain booted from the old image gets the handler only after the qube restarts; until then a change of net qube under the new packages cuts it off." WITH "An HVM running the old stubdomain image needs a restart to get the handler; until then, changing net qubes under the new packages cuts it off."
- REPLACE "Stock packages, for contrast" WITH "Stock packages"

### Reader

1. This fixes live net qube changes for HVMs that use an emulated network card. The stubdomain needs to connect the emulated card to the new net qube when Xen adds a replacement network interface.

2. An HVM without a Xen PV network driver can keep sending traffic through the old net qube even though `qvm-prefs` shows the new one. This commonly affects Windows guests without the Qubes Windows Tools network driver. Users who switch to a more restrictive net qube may mistakenly believe its restrictions apply.

3. The change enables `mdev` in both stubdomain images and shares the network setup script between boot and hotplug. It bridges the new `nic0` interface when the emulated card is in use and drops it when the guest uses a PV driver or started without a net qube. A companion libxl patch supplies the new interface.

4. The existing bridge setup runs only at boot. Reusing it on hotplug handles later interfaces without adding dependencies. Dropping an unused interface prevents the net qube from routing traffic through the stubdomain instead of the guest's own interface.

5. I'd want the actual companion PR link in place of `VMMXEN_PR_URL`. I'd check repeated switches, disconnecting and reconnecting, and what happens when an HVM without a PV driver starts offline and gets its first net qube later. I'd also ask how the upgrade will communicate the need to restart running HVMs.

6. I would have skimmed these sentences:

   > On a bare-metal Qubes OS 4.3.2 host the issue's Linux reproducer showed 20 packets in 20 s still arriving in the old net qube after the change; with the libxl patch and this change they arrive in the new one and none in the old, and the guest reaches the new net qube.

   > Boot and hotplug share one script that handles only the vif of `nic0` and uses only existing BusyBox applets.

7. Yes. I'd want to see how the tests distinguish traffic reaching the new net qube from traffic simply stopping, and whether they cover both stubdomain images and guests with PV drivers.
