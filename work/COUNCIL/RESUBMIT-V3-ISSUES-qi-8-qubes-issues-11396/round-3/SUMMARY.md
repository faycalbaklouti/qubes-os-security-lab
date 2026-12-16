# Council RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11396, round 3 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 33 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11396/round-3/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "In a Fedora-based vault, the split-ssh agent service loads keys without the `-t`, `-h` and `-c` restrictions in `<key>.ssh-add-option` files." WITH "In Fedora-based vaults, the split-ssh agent service ignores `-t`, `-h` and `-c` in `<key>.ssh-add-option` when loading keys."
- REPLACE "This happens at every vault boot if the agent starts automatically." WITH "With automatic startup, this happens at every vault boot."
- REPLACE "The client qube already has policy permission to use the agent but can use the keys without the restrictions the user set." WITH "Policy already allows the client qube to use the agent, but it can use the keys without the user's restrictions."
- REPLACE "The script then loads the key without its options instead of failing." WITH "Instead of failing, the script loads the unrestricted key."
- REPLACE "The fix, QubesOS/qubes-app-linux-split-ssh#3, drops the read test, so the script reads the option file directly." WITH "QubesOS/qubes-app-linux-split-ssh#3 replaces the read test with a direct read of the option file."
- REPLACE "After boot, all three keys signed for the client. After `split-ssh reload work`, the agent refused the `-c` and `-h` keys, and the `-t 30` key had expired." WITH "All three keys signed for the client after boot. After reload, the agent refused the `-c` and `-h` keys. The `-t 30` key had expired."

### Reader

1. The split-ssh agent loads keys without their configured restrictions when it starts in a Fedora-based vault with SELinux enforcing. An authorized client qube can then use keys that should have expired, required confirmation or been limited to specific destinations.

2. Users who rely on those restrictions lose them whenever the agent service starts, including at boot. `split-ssh list` doesn't tell them the restrictions are missing.

3. The linked PR replaces the option file readability test with a direct read.

4. SELinux denies the readability test, which the script interprets as a reason to load the key without options. The text doesn't explain why SELinux permits the direct read.

5. I'd check that the direct read works under the same SELinux policy, that all three restrictions hold after a service restart, and that a genuinely unreadable option file doesn't result in an unrestricted key. Keys without an option file should still load normally.

6. I would have skimmed these sentences:

   > Debian templates have no SELinux, so Debian-based vaults probably aren't affected.

   > Only a Debian 13 container was checked.

   > Written with AI assistance: an AI found and reproduced the bug and wrote this text, but no person re-ran the steps.

7. There is no “Testing and verification” section. I'd open “A client qube signing through the agent, shipped 1.1.0” to check the evidence that the client could actually sign with the restricted keys. The visible reproducer demonstrates only the expiration failure.
