# Responses to council round 2 (plan), RESUBMIT-V3-ISSUES-other-2-qusal-147

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra.

## Blocking

1. Earlier prose review isn't approval of the final text. Accepted: the body changes below, and round 3 is a prose round on
   title.txt and body.md. The only change after round 3 is the pipeline's URL repoint by models_step.py (model list into the
   proof README, links moved to that commit); this lane can't write to the tracker, and the hold calls that a URL-only change.
2. Opening gives the disposition first. Accepted: the Brief summary now opens with the symptom ("Client qubes of
   `sys-wireguard` lose every new connection when the WireGuard config has no `DNS=` line"), and the #148 status follows the
   four items.
3. Reproduction lacks its starting conditions. Accepted: the steps now name the throwaway network qube and client, add the
   dummy `wg0` and its route (run.sh line 57), warn that the `printf` replaces the config, say what the counters measure
   (client packets leaving through `wg0`, run.sh lines 62-63), use the tested address 10.201.0.5 and point to run.sh for
   every command.
4. Title overstates the effect. Accepted: "drops all new client connections" (proof README: "all new client connections
   dropped").
5. Plan claimed "ben-grande's own template". Accepted: withdrawn. The headings follow the convention seen in existing
   reports in the repository (#55, #127 and #142 open with a Commitment block); the body keeps
   only headings we can fill truthfully and leaves out the "I confirm that I have read" block. The #148 points are cited from
   his inline review comments on #148 (snapshot 16 Dec): "I recommend submitting a proxy filter to upstream distributions such
   as Debian and Fedora" and "if `sys-wireguard` is compromised ... filtering 0.0.0.0 doesn't prevent that".

## Non-blocking

- Four numbers kept: agreed; no preference is attributed to Ben about splitting.
- Version, workaround, expected/actual, one fold: kept.
- Bug kind, no security grounds: kept.
- "As you noted" / "you recommended": accepted, "As Ben noted in #148" and "Ben recommended".
- Item 1 W11: accepted, "`qvm-wireguard` puts the endpoint that `sys-wireguard` returns into a dom0 firewall rule without
  checking it."
- Item 3 W11: accepted, "the firewall hook `50-sys-wireguard-var` adds an unconditional `drop` to the `custom-dnat` chain."
- Item 4 W11: accepted, event names removed from the visible text.
- Steps W11/S6: accepted, steps 3 and 4 are separate actions.
- Expected: accepted, "The WireGuard qube drops client DNS requests and forwards other traffic."
- Disclosure and models record: kept; the record has one key per step.
- Title prefix WARN: kept on purpose; qusal has no C: labels and its titles name the formula.

## Decision

Option A with corrections (as the critic chose). Round 3 is a prose round on title.txt and body.md together.
