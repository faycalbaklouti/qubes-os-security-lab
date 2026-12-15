BLOCKING: none
NON-BLOCKING:
- Line 368 ("The XTF `example`, `selftest`, `pv-iopl` and `xsa-296` tests still pass.") triggers `style-check` `[high]` WARN `W11` (four code identifiers in one sentence, limit two) and `S2` (nine-word subject before the verb) | Split the four XTF regression test names across two short sentences, as line 83 already does in "How it was shown", so each sentence keeps a short subject and at most two code identifiers.
- Line 81 ("It is an address of another domain when the returning vCPU was descheduled between that hypercall and the ERETU, and another PV vCPU took a page fault from ring 3 meanwhile.") breaks `S4` (present tense for general behaviour, past tense only for a specific run) by mixing present tense in the main clause with past tense in the `when`-clause, and triggers `W7` after an intervening appositive | Put the verbs in the `when`-clause into the present tense to match the general mechanism in the main clause, and repeat the noun for the received fault address instead of opening with a pronoun.
CHOICE: n/a
VERDICT: ready
