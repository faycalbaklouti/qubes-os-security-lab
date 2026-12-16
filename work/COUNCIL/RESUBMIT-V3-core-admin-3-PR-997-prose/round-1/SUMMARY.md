# Council RESUBMIT-V3-core-admin-3-PR-997-prose, round 1 (prose, QubesOS/qubes-core-admin), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md.round1: openai/gpt-6.3-astra | 3 cuts applied, 0 not found | - | - | 36 s |
| reader body.md.round1: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md.round1

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-3-PR-997-prose/round-1/cut-body.md.round1` (3 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "qubes.ConnectUDP lets a qube reach a UDP port of another qube, as qubes.ConnectTCP does for TCP, once the service from QubesOS/qubes-core-agent-linux#703 is installed. qrexec already refuses a qubes.ConnectUDP call that matches no rule. But a wildcard allow in a policy file numbered above 90 grants it, because 90-default.policy has no deny rule for the service to match first, as it has for qubes.ConnectTCP." WITH "With the UDP forwarding service from QubesOS/qubes-core-agent-linux#703 installed, a wildcard allow in a policy file numbered above 90 lets one qube reach another qube's UDP ports. 90-default.policy explicitly denies qubes.ConnectTCP between qubes but has no such rule for qubes.ConnectUDP. qrexec already refuses calls that match no rule."
- REPLACE "This adds the same deny for qubes.ConnectUDP below the qubes.ConnectTCP block, with a one-line warning and an example in the form of that block." WITH "The new qubes.ConnectUDP block follows qubes.ConnectTCP and mirrors its deny rule, one-line warning and example."
- REPLACE "An administrator's rule for the service then has to be in a policy file numbered below 90, as for qubes.ConnectTCP, and a later allow or ask rule for the service no longer matches between qubes." WITH "Administrators must put rules for the service in a policy file numbered below 90, as for qubes.ConnectTCP. Later allow or ask rules no longer match the service between qubes."

### Reader

1. This brings the default policy for the proposed UDP forwarding service in line with TCP forwarding. Administrators will have to allow UDP forwarding explicitly before the default deny rule takes effect.

2. With the service from qubes-core-agent-linux#703 installed, an administrator’s wildcard allow rule after `90-default.policy` can unintentionally let one qube reach another’s UDP ports.

3. It adds an explicit inter-qube deny rule for `qubes.ConnectUDP` to `90-default.policy`, along with a warning and an example matching the TCP policy.

4. qrexec already denies unmatched calls, but a later wildcard allow gives the call a match. An explicit deny at the same point as TCP prevents that and gives administrators a consistent place to put exceptions.

5. I’d check that an explicit allow before 90 still works, that a later wildcard allow or ask cannot override the deny, and that the rule covers the service arguments used by #703.

6. I’d skim these two sentences:
   > This is not a security fix: nobody has the service before #703 is installed, and the access needs an administrator's matching allow rule.

   > Written with AI assistance: AI models wrote the policy change and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and in a container, with no check by hand.

7. Yes. The trace headings suggest the same late wildcard rule was tested before and after the change. I’d open the summary to see whether an intentional allow before 90 was also tested and whether the tests exercised actual UDP forwarding.
