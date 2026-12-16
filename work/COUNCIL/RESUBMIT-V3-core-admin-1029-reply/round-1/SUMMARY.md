# Council RESUBMIT-V3-core-admin-1029-reply, round 1 (reply, QubesOS/qubes-core-admin), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply-draft.txt: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 33 s |
| reader reply-draft.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 53 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply-draft.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-1029-reply/round-1/cut-reply-draft.txt` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The proper fix is up as two PRs." WITH "The fix is in two PRs."
- REPLACE "written for upstream Xen and without a Signed-off-by yet" WITH "written for upstream Xen without a Signed-off-by"
- REPLACE "together with the guest's" WITH "with the guest's"
- REPLACE "I tested both on a bare-metal Qubes OS 4.3.2 host with the issue's Linux reproducer: on stock packages, after a change of net qube, 20 of the running HVM's packets in 20 s still arrived in the old net qube and none in the new one; with both changes, 0 arrived in the old and 20 in the new, and on netvm none they stopped, while PV, PVH and PV-driver HVM qubes still switch as before." WITH "I ran the issue's Linux reproducer on bare-metal Qubes OS 4.3.2. After switching net qubes on stock packages, the old net qube received 20 packets from the running HVM in 20 s and the new one received none. With both changes, the old received 0 and the new 20. Traffic stopped on `netvm none`. PV, PVH and PV-driver HVM qubes still switch as before."
- REPLACE "Do you want its refusal kept in the meantime," WITH "Should we keep its refusal until then,"
- REPLACE "Ben's two inline requests, integration tests and moving `detach_network` to `property-set:netvm`, concern that refusal code, so I will wait for that decision before touching it." WITH "Ben's inline requests (integration tests and moving `detach_network` to `property-set:netvm`) concern that refusal, so I'll wait for your decision."

### Reader

1. Two companion PRs fix network switching for running HVMs that use only an emulated NIC. The author asks whether core-admin should refuse such switches until both fixes land, and whether to proceed with Ben's requested revisions in the meantime.

2. When someone switches the net qube of a running HVM with only an emulated NIC, traffic silently continues through the old net qube.

3. The libxl patch updates the stubdomain's vif alongside the guest's during NIC hotplug. The Linux stubdomain patch bridges a newly arrived vif and removes it when no emulated NIC needs it. This PR would temporarily reject the switch.

4. Both components need to handle the network change. The temporary refusal would give users an explicit error rather than leave them believing the switch succeeded.

5. I'd want working links to both companion PRs and confirmation that both fixes will ship together on the affected release. If they won't, I'd ask how long we expect to need the refusal and whether it covers only affected HVMs.

6. “I ran the issue's Linux reproducer on bare-metal Qubes OS 4.3.2.” I skimmed this to get to the packet counts. I read the rest.

7. Yes, to check how the packet counts were collected and how the unaffected guest types were tested. There is no “Testing and verification” section in the rendered reply.
