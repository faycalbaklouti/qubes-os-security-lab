# Council RESUBMIT-V3-core-admin-PR-1029-reply-ben, round 1 (reply, QubesOS/qubes-core-admin), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply-round1.txt: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 44 s |
| reader reply-round1.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply-round1.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-PR-1029-reply-ben/round-1/cut-reply-round1.txt` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "I'll do the stubdomain part as a separate PR to qubes-vmm-xen-stubdom-linux: bridge a vif that arrives after boot and serve the new gateway, which also needs a way for qubesd to pass the new gateway in." WITH "I'll open a separate PR to qubes-vmm-xen-stubdom-linux to bridge a vif added after boot and serve the new gateway. qubesd needs a way to pass it in."
- REPLACE "I'll test it end to end on the same setup I used for this PR." WITH "I'll test it end to end on this PR's setup."
- DELETE "The libxl part needs your call."
- REPLACE "Today a NIC hot-add or hot-remove acts only on the guest's domain; the stubdomain gets its vifs once, when libxl starts it, so it keeps the one to the old net qube." WITH "NIC hot-add and hot-remove affect only the guest. libxl gives the stubdomain its vifs only at startup, so it keeps the vif to the old net qube."
- REPLACE "The fix is to mirror the NIC change on the stubdomain, the way libxl already does for PCI." WITH "libxl needs to mirror NIC changes on the stubdomain as it does for PCI."
- REPLACE "I can't send patches to xen-devel, so I can either report it there without a patch, with the reproducer and the libxl places, or write the patch for qubes-vmm-xen if you'd rather Qubes carry it. Which do you prefer?" WITH "I can't send patches to xen-devel. Would you prefer a bug report there with the reproducer and pointers to the relevant libxl code, or a patch for Qubes to carry in qubes-vmm-xen?"
- REPLACE "The stubdomain PR only helps once one of those is in, since without it the stubdomain never gets a new vif." WITH "The stubdomain needs the libxl fix to get a new vif."

### Reader

1. The reply proposes a separate PR to handle network changes in a running stubdomain. It also asks Ben whether to report the underlying libxl problem upstream or carry a Xen patch in Qubes.

2. When someone switches a running guest to another net qube, the stubdomain keeps its connection to the old one. The effect on the guest’s network connectivity is not stated.

3. The proposed stubdomain change would bridge a newly added vif and serve the new gateway. It still needs qubesd to pass in the gateway and libxl to mirror NIC changes to the stubdomain.

4. libxl currently gives the stubdomain its vifs only at startup. It already mirrors PCI changes, which provides a precedent for handling NIC changes.

5. Can this PR work independently of the libxl and stubdomain changes? I’d also check that switching net qubes removes the old connection, establishes the new one and updates the gateway without restarting the guest.

6. “I can't send patches to xen-devel.”

7. No. There’s no “Testing and verification” section in the rendered reply. The author says the end-to-end test is still to come.
