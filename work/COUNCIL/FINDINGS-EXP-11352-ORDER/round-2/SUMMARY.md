# Council FINDINGS-EXP-11352-ORDER, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 18 cuts applied, 0 not found | - | - | 51 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 42 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-11352-ORDER/round-2/cut-docs.patch` (18 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "a net qube keeps the old rules of a qube, and they apply for seconds when its address connects again" WITH "a net qube applies old rules for seconds when an address reconnects"
- REPLACE "the stock package, the same version rebuilt with the fix, and the stock package again" WITH "the stock package, the same version rebuilt with the fix, then stock again"
- REPLACE "The same with address rules, while `qubes-firewall` resolves the hostname rule of another qube (3 s)" WITH "Same switch with IP rules while `qubes-firewall` resolves another qube's hostname rule (3 s)"
- REPLACE "In the test, after the restart the command above printed nothing, and the net qube had no chain for the address." WITH "After the test restart, the command printed nothing and the net qube had no chain for the address."
- REPLACE "The service looks up the host names of `dsthost=` rules" WITH "The service resolves `dsthost=` names"
- REPLACE "service reads the drop-all rules only after the work it is busy with." WITH "service reads the drop-all rules only after its current work ends."
- REPLACE "Rules that were published before the fix is installed stay until the qube stops again or the net qube restarts." WITH "Rules published before the fix was installed stay until the qube stops again or the net qube restarts."
- DELETE "The audit also found a security issue."
- REPLACE "The verification pass also checked the cited code on upstream `main`, at the commits in the last column." WITH "The verification pass also checked the cited code at the upstream `main` commits listed above."
- REPLACE "The first pass tested this case in 10 runs. A qube moved back to a firewall qube that still held its old accept-all chain." WITH "In 10 first-pass runs, a qube returned to a firewall qube that still held its old accept-all chain."
- REPLACE "The numbers in advisory 77 come from the [proof of the fix][sr]. The verdict rests on that proof because the verification logs aren't public." WITH "Advisory 77 uses the [proof of the fix][sr] for its counts and verdict because the verification logs aren't public."
- REPLACE "If a qube is started while its net qube shuts down, `qvm-start` can fail with" WITH "`qvm-start` can fail with"
- DELETE "The fix stays in this tracker."
- REPLACE "Fuzzing. None was done." WITH "Fuzzing."
- REPLACE "**Result: seen in 5 of 5 tries on stock Qubes OS 4.3.2. It is a bug without security impact.** When a qube is started while its net qube shuts down, `qvm-start` can fail with this message:" WITH "**This bug has no security impact.** On stock Qubes OS 4.3.2, `qvm-start` failed in all 5 attempts:"
- REPLACE "The machine was a bare-metal Qubes OS 4.3.2 system with stock packages." WITH "The test ran on bare-metal Qubes OS 4.3.2 with stock packages."
- REPLACE "`c1` is the qube that is started, and `fw1` is its net qube, an app qube that provides network." WITH "The test starts `c1` behind `fw1`, an app qube providing its network."
- REPLACE "The files call the test qubes `c1` and `fw1`, which weren't their names on the test machine. Nothing else was changed." WITH "Only the test qube names changed in these files, to `c1` and `fw1`."

### Reader

1. The audit found that firewall rules held during normal `sys-firewall` startup and shutdown in the cases tested. It also found a separate security issue: a net qube can briefly enforce outdated rules when an address reconnects. The change documents both findings and a separate qube startup failure.

2. Users who tighten firewall rules while a qube is halted or connected elsewhere, or whose new qube inherits an old address, can have traffic reach destinations they blocked. Separately, users starting a qube while its net qube shuts down can get an unexplained “Got empty response from qubesd” error.

3. This change adds an advisory, audit notes, and evidence for the startup failure. The linked upstream fix replaces obsolete firewall rules with a drop-all policy when a qube disconnects, unless another running qube shares its address. It stopped four tested cases but left one confirmed case open.

4. `qubesd` is the only writer of these rules, so it can clear them when a qube disconnects. The remaining case requires a change in `qubes-firewall` because publishing a replacement policy doesn't guarantee that the service has applied it.

5. I'd check three things before merging:
   - Does the advisory distinguish clearly enough between the four cases the fix stopped and the fifth that still leaked? The opening says “one case open,” but the fix section lists two gaps and the final section lists four more untested cases.
   - Does the evidence justify saying the entries stay on *every* Qubes OS 4.3.2 system, given the configurations excluded from testing?
   - Why does the audit describe a manual firewall restart as “not a leak” immediately after reporting that blocked packets got through? The distinction between observed traffic and security classification needs to be clear.

6. I would have skimmed these sentences:

   > The precondition is a running net qube that holds older rules for the address.

   > So it doesn't meet the bar of folder `01`.

   > KSM was off, and the results differ by seconds, so they don't rest on sub-second timing.

   > The verification pass also checked the cited code at the upstream `main` commits listed above.

   > Where the two passes disagree, the independent verification pass takes precedence.

   > Both recounts of the 77 runs matched the proof page.

   > KSM (kernel samepage merging) was off, though no result here depends on timing or memory.

   > The same machine and session ran the second check of the start-up and shutdown tests.

   > Both logs cover only this test.

7. Yes, but there is no collapsed “Testing and verification” section in the supplied text. I'd open the linked proof of the fix to check the packet counts, especially the case that still leaked with the fix installed. The visible comparison table already tells me what to look for.
