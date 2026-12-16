# Council RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11396, round 2 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 37 s |
| reader body.md: openai/gpt-6.3-astra | ok | 1 | not stated: 3 | 30 s |

RESULT: blocking (1 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11396/round-2/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "In a Fedora-based vault, the split-ssh agent service drops the `-t`, `-h` and `-c` options from `<key>.ssh-add-option` files when it loads the keys, so they load with no restriction." WITH "In a Fedora-based vault, the split-ssh agent service loads keys without the `-t`, `-h` and `-c` restrictions in `<key>.ssh-add-option` files."
- REPLACE "The service loads them at every vault boot when the agent starts automatically." WITH "This happens at every vault boot if the agent starts automatically."
- REPLACE "The client qube is already allowed by policy to use the agent. What it gets is use of the keys without the restrictions the user set." WITH "The client qube already has policy permission to use the agent but can use the keys without the restrictions the user set."
- REPLACE "The key is gone after 30 seconds, as it is after `split-ssh reload work`, and `split-ssh list work` prints `The agent has no identities.`" WITH "The key expires after 30 seconds, as after `split-ssh reload work`. `split-ssh list work` prints `The agent has no identities.`"
- REPLACE "Workaround: run `split-ssh reload <agent>` in the vault after it boots. The options then apply until the service starts again." WITH "Workaround: run `split-ssh reload <agent>` in the vault after boot. The options apply until the service restarts."
- REPLACE "After a vault boot, a client qube got signatures from keys with `-c`, `-t 30` and `-h github.com`. After `split-ssh reload work`, the agent refused the `-c` and `-h` keys, and the `-t 30` key had expired." WITH "After boot, all three keys signed for the client. After `split-ssh reload work`, the agent refused the `-c` and `-h` keys, and the `-t 30` key had expired."

### Reader

1. On Fedora-based vaults with SELinux enforcing, split-ssh silently ignores per-key restrictions when the agent service starts. Reloading the agent manually restores the restrictions.

2. Users who set key lifetimes, destination restrictions or confirmation requirements lose those protections at service startup. A client qube already allowed to use the agent can obtain signatures that the configured restrictions should prevent.

3. Not stated. The issue links to QubesOS/qubes-app-linux-split-ssh#3 but doesn't describe the fix.

4. Not stated.

5. I'd check that the fix applies all three restrictions at boot and after a service restart. I'd also check that an unreadable option file prevents the key from loading, while a key with no option file still loads normally. Does the fix require any broader SELinux permissions?

6. I skimmed these sentences:

   > Debian-based vaults probably aren't affected, since Debian templates have no SELinux.

   > Only a Debian 13 container was checked, not a Debian-based vault.

   > The lines below are cut from the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9b40a2fe1af5542cf8d406b1f098b27d43bb0c4d/proofs/QubesOS__qubes-app-linux-split-ssh__selinux-option-files/README.md)'s log, and the qube prompts are shortened.

7. There's no “Testing and verification” section. I would open “A client qube signing through the agent, shipped 1.1.0” because successful signing establishes the impact on the client qube more directly than a key remaining in the agent's listing.
