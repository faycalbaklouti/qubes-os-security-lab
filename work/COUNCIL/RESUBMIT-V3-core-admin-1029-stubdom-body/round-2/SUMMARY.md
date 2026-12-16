# Council RESUBMIT-V3-core-admin-1029-stubdom-body, round 2 (prose, QubesOS/qubes-vmm-xen-stubdom-linux), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 42 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 20 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-1029-stubdom-body/round-2/cut-body.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "After a live change of net qube, that traffic keeps leaving through the old net qube while `qvm-prefs` shows the new one." WITH "After a live switch, traffic still leaves through the old net qube while `qvm-prefs` shows the new one."
- REPLACE "The Linux reproducer from the issue showed this on Qubes OS 4.3.2." WITH "The issue's Linux reproducer showed this on Qubes OS 4.3.2."
- REPLACE "An mdev rule now runs the same setup for a vif that appears after boot, so the emulated NIC follows the guest to the new net qube." WITH "An mdev rule repeats this setup for later vifs, so the emulated NIC follows the guest to the new net qube."
- REPLACE "`mdev` now runs in both images, including the standard one used by HVMs without audio or `stubdom-qrexec`." WITH "`mdev` now also runs in the standard image used by HVMs without audio or `stubdom-qrexec`."
- REPLACE "Boot and hotplug share one script that handles only the vif of `nic0` and uses only existing BusyBox applets." WITH "Boot and hotplug share a script limited to `nic0`'s vif and existing BusyBox applets."
- REPLACE "This also requires the libxl change in QubesOS/qubes-vmm-xen (a separate PR), which adds a stubdomain vif on each change of net qube. Without the libxl change, a change of net qube doesn't run the handler." WITH "The separate libxl patch in QubesOS/qubes-vmm-xen adds a stubdomain vif on each net qube change. Without it, the switch doesn't trigger the handler."
- REPLACE "The DHCP server still offers the original gateway address, and the guest keeps using it." WITH "The guest keeps using the original gateway address that DHCP still offers."
- REPLACE "The net qube answers ARP for it, so traffic flows, but `ping` of the gateway address itself is not expected to work." WITH "The net qube answers ARP for it, so traffic flows, but pinging that address isn't expected to work."
- REPLACE "An HVM running the old stubdomain image needs a restart to get the handler. Until then, changing net qubes under the new packages cuts it off." WITH "An HVM using the old image gets the handler only on restart. Until then, switching net qubes under the new packages cuts it off."
- REPLACE "An HVM with a PV driver drops the new vif at once and the net qube's route for the guest stays on the guest's own vif;" WITH "With a PV driver, the stubdomain drops the new vif at once and the net qube keeps routing through the guest's vif;"
- REPLACE "I didn't test a Windows guest, the MiniOS stubdomain, or USB passthrough through the full image after the change." WITH "I didn't test a Windows guest, the MiniOS stubdomain, or USB passthrough with the patched full image."

### Reader

1. This fixes live net qube switching for HVMs that use an emulated network card. The stubdomain needs to connect the replacement network interface to its bridge so traffic follows the user's choice.

2. Traffic continues through the old net qube even though `qvm-prefs` shows the new one. This affects HVMs without a Xen PV network driver, commonly Windows guests without the Qubes Windows Tools network driver.

3. An `mdev` rule runs the same bridge setup at boot and when a new vif appears. It drops the new vif if the guest unplugged the emulated NIC or started without a net qube. A separate libxl change supplies the replacement vif.

4. The existing bridge setup runs only at boot. Reusing it on hotplug handles later switches, while dropping unnecessary vifs prevents the net qube from preferring the stubdomain's route over the guest's own route.

5. I'd check how the handler distinguishes an unplugged NIC from one still being initialized, whether repeated switches work, and what happens when attaching a net qube to an initially disconnected HVM. I'd also check how the two packages will be coordinated during upgrades.

6. I would have skimmed these sentences:

   > Users reported it in QubesOS/qubes-issues#6829.

   > The issue's Linux reproducer showed this on Qubes OS 4.3.2.

   > With the libxl patch and this change, the packets arrive in the new net qube and none in the old, and the guest reaches the new net qube.

   > Written with AI assistance: Claude Fable 5.1 wrote the two commits and the test scripts, Claude Fable 5.1 and Claude Opus 5.5 wrote this text, GPT 6.3 Astra reviewed the commits and trimmed the text, the images were built and tested by the scripts on a bare-metal Qubes OS 4.3.2 host, and nothing was checked by hand.

7. Yes. I'd want to see whether the tests covered Windows as well as the Linux reproducer, and how they verified that traffic stopped reaching the old net qube without breaking networking for PV guests.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-1029-stubdom-body/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This concerns a virtual network interface that appears after the stubdomain boots. The change would connect that interface to the bridge.

2. The title implies that a late interface currently misses the bridge. Who is affected and what security impact this has are not stated.

3. It bridges a vif that appears after boot.

4. Not stated.

5. What causes the vif to appear late? What security boundary does the current behavior break? Does the fix also handle interfaces present at boot and interfaces removed and added again?

6. None. I read the entire title.

7. Yes. I'd want to see the failure before the fix, the same scenario working afterward, and evidence supporting the security classification. No testing section is visible in the supplied text.
