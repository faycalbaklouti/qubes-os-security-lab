# Council RESUBMIT-V3-core-admin-PR-1029-reply-ben-622, round 1 (reply, QubesOS/qubes-core-admin), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply-622-round1.txt: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 38 s |
| reader reply-622-round1.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply-622-round1.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-PR-1029-reply-ben-622/round-1/cut-reply-622-round1.txt` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "No, it only blocks an HVM whose guest is still using the emulated card." WITH "No, only an HVM still using the emulated card."
- REPLACE "The check refuses when the qube is running, has a stubdomain, and the stubdomain's xenstore `device/vif` directory still lists an interface." WITH "It blocks a running qube only if its stubdomain still lists an interface under `device/vif` in xenstore."
- REPLACE "An HVM with PV network drivers unplugs the emulated card at boot, and the Linux stubdomain removes its interface on that `DEVICE_DELETED` event, so its `device/vif` directory is empty and it switches netvm while running as before." WITH "PV network drivers unplug the emulated card at boot. On `DEVICE_DELETED`, the Linux stubdomain removes the interface, leaving `device/vif` empty so the running HVM can switch netvm."
- REPLACE "I checked this on a running system: PV, PVH and PV-driver HVM qubes all changed netvm;" WITH "In a live test, PV, PVH and PV-driver HVM qubes changed netvm;"
- REPLACE "The check sits at the top so that a refused change touches nothing, neither the `deferred-netvm-original` feature nor `detach_network()`." WITH "Checking first rejects the change before setting `deferred-netvm-original` or calling `detach_network()`."

### Reader

1. The reply explains which running qubes can change their NetVM. Only an HVM still using its emulated network card is blocked.

2. Not stated. The reply identifies the affected HVMs but doesn't say what goes wrong if they switch NetVMs today.

3. The change checks the stubdomain's `device/vif` entries in Xenstore and rejects the switch before recording the original NetVM or detaching the network.

4. The interface disappears when the PV driver unplugs the emulated card. Checking for its presence avoids blocking HVMs that have switched to PV networking. Checking early avoids changing state on refusal.

5. I'd check whether a switch during boot can race with `DEVICE_DELETED`, and whether a failed Xenstore read is distinguishable from an empty `device/vif` directory. I'd also verify that a refused switch leaves the original network connection intact.

6. “PV network drivers unplug the emulated card at boot.”

7. No. There's no “Testing and verification” section in the rendered reply. The inline test result already answers which qubes could switch NetVMs.
