# RESPONSES: RESUBMIT-ISSUES-qi-1-11319, round 3 (clean)

Author of these answers and of the revision: anthropic/claude-opus-5-5 (15 Dec 2026, the writer while Claude Fable 5.2 access is constrained). All three critics had no blocking point and said "ready after the non-blocking changes". The accepted changes below are in `body.md` and `body.src.md`; round 4 is the confirmation round, run with the author flag Claude Opus 5.5.

Source check for the reload sentence (used in GPT N1, Neon N3 and Opus N1): `qvm-firewall --reload` calls `vm.firewall.reload()` (qubes-core-admin-client v4.3.36, 57a4b6c6, `qubesadmin/tools/qvm_firewall.py` lines 139 and 216-217), which sends `admin.vm.firewall.Reload`; qubesd fires `firewall-changed` (qubes-core-admin v4.3.53, 16d5a733, `qubes/api/admin.py` lines 1822-1832); the handler calls the net qube's `reload_firewall_for_vm()` (`qubes/vm/mix/net.py` lines 761-765), which removes and rewrites `/qubes-firewall/<ip>/` from `qdb_entries()` (lines 506-520); and `qdb_entries()` skips expired rules (`qubes/firewall.py` lines 652-654). So the command should remove the expired rule from sys-firewall; it was not run, and the body says so.

## openai/gpt-6.3-astra

N1 (S2, W4: "Reloading the rules with ..., or restarting the qube or sys-firewall, should also remove the expired rule." has a compound subject). Accepted, together with Opus N1: the sentence now names one untested case, with a short subject and the reason: "`qvm-firewall personal --reload` should also remove the expired rule, since it makes qubesd write the rules again, but I didn't test it." The two restart cases are left out of the visible text (D6 row 5: one untested item).

N2 (T2, T3: "such a rule" and "one" both point back to an indefinite noun). Accepted: "Only qubes with a temporary allow rule are affected. Users create one with the "Allow full access for" option in Qube Settings or with `expire=` in `qvm-firewall`." The exact GUI label stays.

N3 (title, release, template). Keep: no change. The title stays because the kind tag did not change (brief).

N4 (security grounds and scope). Keep: no change.

N5 (steps and observations). Keep: no change.

N6 (cause, workaround and proof; one fold). Keep: no change apart from N1.

N7 (disclosure). Keep; the review list changes per Neon N1.

## ai-gateway/gemini/gemini-4-neon

N1 (the model line omits Gemini 4 Neon from "review by"). Accepted: its critique in this run is valid, so the list now reads "review by Claude Opus 5.5, GPT 6.3 Astra, Claude Fable 5.2, Gemini 4 Carbon and Gemini 4 Neon". With the author flag Claude Opus 5.5, council.py picks GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon for round 4, all already named.

N2 (W7: "it" in sentence 5 can mean qubesd or the rule). Accepted: "After the restart, qubesd no longer removes the rule from sys-firewall when it expires, although `qvm-firewall` stops listing it." Both remaining pronouns refer to the rule.

N3 (S2 heavy subject in the workaround paragraph). Accepted: same change as GPT N1.

N4 (the cause sentence leaves out that qubesd loads a qube's firewall rules only on first access after a restart). Rejected. The sentence is a cause pointer with one permalink (D3.7), and it is correct on its own: at v4.3.53 `load()` sets no timer and `save()` is the only caller of `call_later` (checked by this round's Opus critic against the linked lines). When the rules are loaded changes neither the symptom nor the workaround. The full mechanism, including the `net.py` change marmarek reviewed, is in QubesOS/qubes-core-admin#999, which carries the explanation (ben's steer of 12 Dec).

N5 ("an address" lets the reader paste a host name). Accepted: "Replace `<ADDR>` with an IP address outside Qubes OS that answers ping."

## anthropic/claude-opus-5-5

N1 (D6 row 5: three untested ways out are visible). Accepted, keeping one case: the reload command, because it rewrites the rules without changing them or restarting a qube, and its code path is checked above. Restarting the qube or sys-firewall is left out.

N2 (the model line has to match the run that ships). Accepted: Gemini 4 Neon added to "review by" (valid critique in this run). This revision is by Claude Opus 5.5, who is already named in "text by".

## Size

`wc -w body.md`: 907 before, 909 after (the model line gains a reviewer; the workaround sentence is shorter). Style check after the revision: exit 0, 0 failures; WARN title prefix (the brief allows a title change only on a kind change) and WARN S6 on the fixed-form Models used line; the S2 note on the workaround sentence is gone.
