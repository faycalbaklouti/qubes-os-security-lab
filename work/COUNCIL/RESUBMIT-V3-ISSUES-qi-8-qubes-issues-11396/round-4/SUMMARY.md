# Council RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11396, round 4 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 36 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 19 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11396/round-4/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Policy lets the client use the agent, and the per-key limits are what still restrict it." WITH "Policy lets the client use the agent. Per-key limits restrict its use."
- REPLACE "The agent service drops the limits each time it loads the keys, so at every vault boot when the agent starts automatically." WITH "The agent service drops the limits whenever it loads the keys, including at every vault boot with automatic startup."
- REPLACE "I reproduced this on Qubes OS 4.3.2 with the shipped 1.1.0. After a vault boot, the client signed" WITH "On Qubes OS 4.3.2 with the shipped 1.1.0, the client signed after a vault boot"
- REPLACE "QubesOS/qubes-app-linux-split-ssh#3 replaces the read check with a direct read of the option file." WITH "QubesOS/qubes-app-linux-split-ssh#3 reads the option file directly instead."
- REPLACE "The key is still listed after 40 seconds, and the audit log has:" WITH "After 40 seconds the key is still listed. The audit log shows:"
- REPLACE "The options worked in a Debian 13 container without SELinux. A Debian-based vault wasn't tested." WITH "The options worked in a Debian 13 container without SELinux. No Debian vault was tested."

### Reader

1. The Split SSH agent silently loads keys without their configured restrictions when it starts in a Fedora vault with SELinux enforcing. A client qube allowed to use the agent can then get signatures that the key owner intended to forbid.

2. Users of `qubes-split-ssh` who set per-key restrictions in an affected vault lose confirmation prompts, destination restrictions and key expiration whenever the service starts. A compromised client with agent access can use those keys without the restrictions, and `split-ssh list` gives the user no indication that they're missing.

3. QubesOS/qubes-app-linux-split-ssh#3 reads the option file directly instead of checking its readability first.

4. SELinux denies the preliminary readability check, which the script treats as a reason to load the key without options. The text doesn't explain why reading the file directly succeeds where the check fails.

5. I'd check what happens when the option file exists but genuinely cannot be read. Does the agent refuse to load that key? I'd also want to see all three restrictions enforced after a service restart and a vault boot with the proposed fix, and confirm that keys without option files still load normally.

6. I would have skimmed these sentences:

   > Policy lets the client use the agent.

   > Per-key limits restrict its use.

   > The options worked in a Debian 13 container without SELinux.

   > No Debian vault was tested.

   > Written with AI assistance: an AI found and reproduced the bug and wrote this text, but no person re-ran the steps.

7. There is no “Testing and verification” section in the rendered issue. I'd open “A client qube signing through the agent, shipped 1.1.0” because the visible reproducer shows that a key remains listed, while the security claim rests on the client actually obtaining signatures.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11396/round-4/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. Split SSH loads keys in a Fedora vault but ignores the restrictions specified in `.ssh-add-option`. The issue is marked as a medium-priority security problem.

2. Users who rely on `.ssh-add-option` restrictions in a Fedora vault have their keys loaded without those restrictions.

3. Not stated.

4. Not stated.

5. Which restrictions are ignored? Can a client qube use a key in circumstances the user intended to forbid? Does the fix preserve normal key loading?

6. None. I read the entire title.

7. Yes. I'd want to see a restricted key used successfully before the fix and the same operation denied afterward. No testing section is visible here.
