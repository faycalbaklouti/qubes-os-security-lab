# Council RESUBMIT-V3-core-admin-PR-1029-reply-ben, round 2 (reply, QubesOS/qubes-core-admin), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply-ben-v2-round2.txt: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 34 s |
| reader reply-ben-v2-round2.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply-ben-v2-round2.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-PR-1029-reply-ben/round-2/cut-reply-ben-v2-round2.txt` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Yes, I'd like to do both parts, with one limit on the libxl side." WITH "Yes, I'd like to do both."
- REPLACE "For libxl, I think the fix is to treat a NIC hot-add or hot-remove on an HVM with a stubdomain the way libxl already treats PCI: remove or add the matching vif on the stubdomain as well." WITH "I'd have libxl mirror HVM NIC hot-add and hot-remove on the stubdomain's matching vif, as it does for PCI."
- REPLACE "As far as I can see, a NIC hotplug in libxl targets only the guest domain, and the stubdomain gets its vifs when it starts, so after the netvm change it keeps its vif on the old net qube." WITH "As far as I can see, libxl hotplugs NICs only on the guest. The stubdomain gets its vifs at startup and keeps its vif on the old net qube after a netvm change."
- REPLACE "The limit is that I can't send a patch to xen-devel, since Xen takes patches only with a Signed-off-by from a person under the DCO." WITH "I can't send a patch to xen-devel because Xen requires a person's Signed-off-by under the DCO."
- REPLACE "I can send a bug report there with the reproducer and the libxl places, or a patch to qubes-vmm-xen if you'd rather Qubes carry it. Which do you prefer?" WITH "Would you prefer a bug report there with the reproducer and relevant libxl code locations, or a patch for Qubes to carry in qubes-vmm-xen?"
- REPLACE "For the stubdomain, I think it needs to bridge a vif that arrives after boot and serve the new gateway, which it reads today from the `-qubes-net:` boot arguments, so some way to pass the new one in is needed too." WITH "I'd have the stubdomain bridge a vif added after boot and serve the new gateway. It currently reads the gateway from the `-qubes-net:` boot arguments, so we'd need a way to pass in the new one."
- REPLACE "I'd send that as a separate PR to qubes-vmm-xen-stubdom-linux, tested end to end on the setup where I reproduced this bug, with xen-libs and the stubdomain built from release4.3." WITH "I'd send a separate PR to qubes-vmm-xen-stubdom-linux and test it end to end on the original reproducer setup with xen-libs and the stubdomain built from release4.3."
- REPLACE "On its own it has no new vif to bridge, so it depends on the libxl part." WITH "Without the libxl change, there's no new vif to bridge."

### Reader

1. The author proposes fixing HVM net qube changes in both libxl and the Linux stubdomain. They ask whether to report the libxl bug upstream or have Qubes carry a patch.

2. When someone changes a running HVM's net qube, the stubdomain keeps its network interface on the old net qube. The user-visible consequence isn't stated.

3. The proposed libxl change would add and remove matching network interfaces in the stubdomain whenever it does so in the guest. The stubdomain would bridge the new interface and serve the new gateway.

4. libxl already mirrors PCI hotplug operations. The stubdomain needs libxl to provide the new interface, and it currently gets its gateway only at boot.

5. How will the stubdomain receive the new gateway? I'd check that switching net qubes removes the old interface, that disconnecting and reconnecting works, and that both changes pass the original reproducer together.

6. “Yes, I'd like to do both.”

7. There's no “Testing and verification” section in this reply. I'd open one on the eventual PR to see whether the two changes work together.
