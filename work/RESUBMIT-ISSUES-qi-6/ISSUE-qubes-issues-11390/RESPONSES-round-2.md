# RESUBMIT-ISSUES-qi-6-11390, round 2 (prose): responses

Written by anthropic/claude-opus-5-5, 15 Dec 2026. Valid critiques: Gemini 4 Neon and GPT 6.3 Astra (Gemini 4 Carbon timed out).

## ai-gateway/gemini/gemini-4-neon

- B1, "hashes and signs the files" is wrong (the script signs the buildinfo): accepted. Sentence 1: "The RPM signing step of Qubes Builder v2 writes the SHA-256 hash and size of files outside the build directory into the signed buildinfo, when the buildinfo lists them." (seven-word subject).
- B2, the hardening reason is a non-sequitur: accepted. The last sentence now gives both reasons the evidence supports: "I report it as hardening: such a build can already get its own RPMs signed, and no security impact is shown, because the test shows only what the signer records, not who can read it." Sentence 2 is "The build executor writes the buildinfo, and the signing host reads it."
- B3, GPT credited before a completed review: answered. GPT 6.3 Astra completed a valid critique in this round, and Gemini 4 Carbon in round 1, so all three names in the line come from the record (CONSTRAINTS.md now states the rule).
- NB "for every entry": accepted ("for each file in the `Checksums-Sha256` list").
- NB step parallelism and "that ... that": accepted. "In a qubes-builderv2 checkout at 12fc331:" is above the list, every step starts with an imperative, step 2 says "a buildinfo inside that directory which lists the file".
- NB container sentence placement: accepted; it is its own paragraph after the cause.
- NB "the checksums include the file": accepted ("puts the hash and size of the outside file into the signed buildinfo").
- NB kept-title WARN: answered in NOTES.md.

## openai/gpt-6.3-astra

- B1, the signed object is the buildinfo: accepted (see Neon B1).
- B2, signing permission doesn't prove harmlessness: accepted (see Neon B2); the text no longer derives "hardening" from the RPM signing alone.
- NB release wording "Qubes OS 4.3 (Qubes Builder v2, `12fc331`)": accepted in part. "R4.3 (qubes-builderv2 12fc331)": R4.3 is the form 74% of human reports use (ISSUES.md s. 4); the commit replaces "main" so the starting state stays reproducible.
- NB "The build executor writes the buildinfo. The signing host reads it.": accepted as one sentence with "and".
- NB checkout at 12fc331: accepted.
- NB header quotation: kept with its permalink.
- NB Actual wording: accepted.
- NB evidence placement: kept as proposed (permalink, container limitation, PR link, one fold).
- NB attribution: accepted; the line names the three critics with completed reviews.
