# Council FINDINGS-EXP-11352-ORDER, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 22 cuts applied, 0 not found | - | - | 41 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 47 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-11352-ORDER/round-3/cut-docs.patch` (22 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "See the [proof folder][proof] for runs, scripts and logs, and the [audit notes][notes] for how the finding came up." WITH "See the [proof folder][proof] for runs, scripts and logs, and the [audit notes][notes]."
- REPLACE "The time spans the first to the last of these packets." WITH "Time runs from the first packet to the last."
- REPLACE "A restarted net qube holds no" WITH "After a restart, the net qube holds no"
- REPLACE "The links point at qubes-core-admin v4.3.53 and qubes-core-agent-linux v4.3.48, the versions in Qubes OS 4.3.2." WITH "Qubes OS 4.3.2 uses qubes-core-admin v4.3.53 and qubes-core-agent-linux v4.3.48."
- REPLACE "The shutdown handler only detaches the qubes connected to the qube that stopped. Nothing removes the rules of that qube from its net qube." WITH "The shutdown handler detaches connected qubes but leaves the stopped qube's rules in its net qube."
- DELETE "The audit also found a security issue."
- REPLACE "The audit checked whether blocked traffic could get through while a firewall qube started, shut down or gained a client on Qubes OS 4.3.2." WITH "We checked whether blocked traffic got through as a firewall qube started, shut down or gained a client on Qubes OS 4.3.2."
- REPLACE "The cases with left-behind rules, with the stock package, with the fix and with the stock package again" WITH "Left-behind rules: stock package, fixed package, then stock again"
- REPLACE "The verification pass then tried four other cases:" WITH "Verification covered four other cases:"
- REPLACE "In each of these, blocked packets got through for seconds." WITH "Blocked packets got through for seconds in all four cases."
- DELETE "So the verdict changed to a security issue, `sec:low`."
- REPLACE "The first pass saw it in 3 of 7 such starts, and the verification pass in 5 of 5." WITH "It occurred in 3 of 7 starts on the first pass and 5 of 5 on verification."
- REPLACE "This page rates the case `bug:low`, because the failure was injected inside the firewall qube and nothing that a connected qube does was shown to cause it." WITH "We rate it `bug:low` because the failure was injected inside the firewall qube. No connected qube was shown to cause it."
- REPLACE "The [earlier #11352 proof][p11352] shows it, and the verification pass saw it again." WITH "Verification confirmed the [earlier #11352 proof][p11352]."
- DELETE "They show only what was tried."
- REPLACE "The test starts `c1` behind `fw1`, an app qube providing its network." WITH "`fw1` provides the network for `c1`."
- REPLACE "The test ran these steps in dom0 once for each delay in the table below" WITH "We ran these steps in dom0 once per delay"
- REPLACE "The main runs of the start-up and shutdown tests, on another bare-metal Qubes OS 4.3.2 machine, requested 7 starts while the firewall qube shut down." WITH "On another bare-metal Qubes OS 4.3.2 machine, we requested 7 starts while the firewall qube shut down."
- REPLACE "That excerpt ends before the last line of the exception, so it doesn't show whether the cause is the same." WITH "The excerpt omits the last exception line, so the cause may differ."
- REPLACE "A fix. None was written or tested." WITH "No fix was written or tested."
- REPLACE "the steps of the test with the clock of dom0, and the output of each `qvm-start`" WITH "test steps with dom0 timestamps and each `qvm-start` result"
- REPLACE "the part of the test driver that ran these starts" WITH "the test driver excerpt for these starts"

### Reader

1. This is an audit of whether Qubes OS 4.3.2 enforces firewall rules during startup, shutdown and changes of net qube. Normal startup and shutdown passed the tests, but a net qube can briefly enforce outdated rules when an address is reused. The audit also documents a separate qube startup failure and retracts an earlier claim about firewall service failures.

2. Users who tighten firewall rules while a qube is halted or elsewhere, or create a qube that inherits an old address, can have traffic escape their restrictions for several seconds. Separately, starting a qube while its net qube shuts down can fail with an unexplained empty response from qubesd.

3. The change adds an advisory, audit results and evidence for the startup failure. It describes a proposed upstream fix that replaces obsolete rules with a drop-all policy and gives users a workaround. The proposed fix prevented leaks in four tested cases but failed in a fifth.

4. qubesd is the sole writer of these rules, so it can replace them when a qube disconnects. This avoids leaving permissive rules behind while preserving rules needed by another running qube with the same address. A busy firewall service can still delay enforcement.

5. I would check three things before merging:

   - Why is a demonstrated breach of a documented firewall protection classified under `outside-threat-model-worth-fixing`?
   - Does the workaround cover the remaining failure when the firewall service stays busy? The advisory recommends it generally but acknowledges that this case wasn't tested.
   - Does the verification command distinguish the rules published in QubesDB from the rules actually enforced by nftables? The remaining failure makes that distinction important.

6. I would have skimmed these sentences because they repeat earlier information or describe the audit process rather than its results:

   - “The precondition is a running net qube that holds older rules for the address.”
   - “The finding breaks a documented protection, but only for seconds, and only after the net qube held less strict rules for the same address.”
   - “Where the two passes disagree, the independent verification pass takes precedence.”
   - “Both recounts of the 77 runs matched the proof page.”
   - “The repeats and their counts aren't in this tracker.”
   - “KSM (kernel samepage merging) was off, though no result here depends on timing or memory.”
   - “The links point at qubes-core-admin v4.3.53, the version in Qubes OS 4.3.2.”

7. There is no collapsed “Testing and verification” section in the supplied text. I would open the linked proof of the firewall fix, particularly to compare the four successful cases with the remaining failure and check the limits of the workaround.
