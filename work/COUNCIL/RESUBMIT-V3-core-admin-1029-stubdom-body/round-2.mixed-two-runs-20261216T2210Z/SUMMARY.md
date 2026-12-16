# Council RESUBMIT-V3-core-admin-1029-stubdom-body, round 2 (prose, QubesOS/qubes-vmm-xen-stubdom-linux), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 40 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 27 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-1029-stubdom-body/round-2/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The Linux reproducer from the issue showed this on Qubes OS 4.3.2." WITH "The issue's Linux reproducer showed this on Qubes OS 4.3.2."
- REPLACE "With the libxl patch and this change, the packets arrive in the new net qube and none in the old, and the guest reaches the new net qube." WITH "With both patches, only the new net qube receives the packets, and the guest reaches it."
- REPLACE "An mdev rule now runs the same setup for a vif that appears after boot, so the emulated NIC follows the guest to the new net qube." WITH "An mdev rule applies the boot setup to new vifs so the emulated NIC follows the guest to the new net qube."
- REPLACE "`mdev` now runs in both images, including the standard one used by HVMs without audio or `stubdom-qrexec`." WITH "`mdev` now also runs in the standard image used by HVMs without audio or `stubdom-qrexec`."
- REPLACE "Boot and hotplug share one script that handles only the vif of `nic0` and uses only existing BusyBox applets." WITH "Boot and hotplug share a script limited to `nic0`'s vif and existing BusyBox applets."
- REPLACE "This also requires the libxl change in QubesOS/qubes-vmm-xen (a separate PR), which adds a stubdomain vif on each change of net qube. Without the libxl change, a change of net qube doesn't run the handler." WITH "Each net qube switch needs the separate libxl patch in QubesOS/qubes-vmm-xen to add a stubdomain vif and trigger the handler."
- REPLACE "The net qube answers ARP for it, so traffic flows, but `ping` of the gateway address itself is not expected to work." WITH "The net qube answers ARP for it, so traffic flows, but `ping` to that address isn't expected to work."
- REPLACE "An HVM running the old stubdomain image needs a restart to get the handler. Until then, changing net qubes under the new packages cuts it off." WITH "Until an HVM using the old stubdomain image restarts to load the handler, switching net qubes under the new packages cuts it off."
- REPLACE "I didn't test a Windows guest, the MiniOS stubdomain, or USB passthrough through the full image after the change." WITH "Not tested: Windows guests, the MiniOS stubdomain or USB passthrough with the patched full image."

### Reader

1. Switching a running HVM to another net qube can leave its emulated network card connected to the old one. This patch handles network interfaces added after boot, together with a companion libxl change.

2. Users of HVMs without a Xen PV network driver, commonly Windows guests without the Qubes Windows Tools network driver, can see the new net qube in `qvm-prefs` while traffic still goes through the old one. Untrusted software in the guest can bypass the user's choice of network.

3. An `mdev` rule runs the same bridge setup used at boot when a new vif appears. It drops the vif if the guest unplugged the emulated NIC at boot or started without a net qube. The companion libxl patch supplies the new vif on each switch.

4. The existing bridge setup runs only at boot. Reusing it on hotplug lets the emulated NIC follow the switch. Dropping unwanted vifs prevents the net qube from routing through the stubdomain instead of the guest.

5. I'd check which libxl PR this requires and how the two packages will be rolled out. I'd also want to see repeated switches, disconnecting and reconnecting, and a guest that starts without a net qube. Does the latter intentionally need a restart to use an emulated NIC? Does the original gateway address cause any problems beyond `ping`?

6. I would have skimmed these sentences:

   > Users reported it in QubesOS/qubes-issues#6829.

   > The issue's Linux reproducer showed this on Qubes OS 4.3.2.

   > Written with AI assistance: Claude Fable 5.1 wrote the two commits and the test scripts, Claude Fable 5.1 and Claude Opus 5.5 wrote this text, GPT 6.3 Astra reviewed the commits and trimmed the text, the images were built and tested by the scripts on a bare-metal Qubes OS 4.3.2 host, and nothing was checked by hand.

7. Yes. I'd want to see how the tests established that traffic stopped reaching the old net qube, whether they covered Windows as well as Linux, and what happened to running guests during the upgrade.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-1029-stubdom-body/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This changes how the stubdomain handles a virtual network interface that appears after boot. The title classifies it as a medium-priority security fix.

2. The title implies that a late-arriving vif isn't bridged. The consequences and who is affected are not stated.

3. It adds a vif that appears after boot to the bridge.

4. Not stated.

5. What causes the vif to appear late? What security boundary does the current behavior break? Does the fix also handle interfaces present at boot without disrupting existing networking?

6. None. I read the entire title.

7. Yes. I'd want to see the security impact reproduced and both interface arrival orders tested. The title alone doesn't establish either.
