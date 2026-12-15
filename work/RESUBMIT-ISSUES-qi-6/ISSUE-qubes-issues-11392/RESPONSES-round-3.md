# RESUBMIT-ISSUES-qi-6-11392, round 3 (prose): responses

Written by anthropic/claude-opus-5-5, 15 Dec 2026. Valid critiques: Gemini 4 Neon and GPT 6.3 Astra (Gemini 4 Carbon timed out).

## ai-gateway/gemini/gemini-4-neon

- B1, step 1 fails as written (root-filesystem path, git's ownership check): accepted. Step 3 puts the bare copy under `/opt` and says why (root filesystem, seen by the resources qube) and sets `safe.directory '*'`, as the test's prep-tpl.sh did, now inside a throwaway template clone only. Step 4 is the full `insteadOf` command with an uppercase placeholder (`COPY`).
- B2, `test-net` doesn't exist: accepted. Step 1 creates the throwaway net qube `test-net`; step 6 passes it as the test did.
- B3, "the original file" and the unintroduced marker tag: accepted. The visible excerpt no longer shows the sha256 line; the sentence before it says "The script it installed in dom0 then starts with the added line:". The fold summary explains that the sha256 in the log is of the file before the marker tag was replaced.
- NB "Only users ... are affected": kept, as GPT advised; it follows the QSB Affected-systems form (SECURITY-WRITING.md s. 3).
- NB repetition of "the 2019 commit" and "the installer": accepted ("The installer checks the signature of the 2019 root commit, which doesn't cover the version it installs, so checking the printed key doesn't help.").
- NB vague "it" and "had added": accepted ("I reproduced the attack on Qubes OS 4.3.2: the installer printed "Good signature" and copied the modified script into dom0.").
- NB preamble describing the steps: accepted in part. The preamble now states the precondition a reader needs (a system without the tool installed) and points to the setup scripts, as GPT asked.
- NB step 1 bundles actions: accepted; eight single-action steps.
- NB step 2 narration and `res-main-tampered`: accepted in part. Step 5 keeps one sentence on how the test pointed `install.sh` at the clone, because the issue must not present an untested alternative as the tested procedure (GPT, round 2); the resources qube is now `res-tampered` in the steps and the fold.
- NB possessive and tense in Actual: accepted ("shows a good signature that Elliot Killick made in 2019 and exits 0. The script it installed in dom0 then starts with ...").

## openai/gpt-6.3-astra

- B1, `test-net` assumed: accepted (step 1).
- B2, cleanup assumes no earlier installation: accepted. The preamble asks for a system where the tool isn't installed yet; step 8 removes only what the test created.
- NB "Qubes OS 4.3" instead of "R4.3": rejected. R4.3 is the release form 74% of human reports use (ISSUES.md s. 4) and the one maintainers' own reports use; the line adds the tested commit.
- NB attacker, boundary and precondition: kept.
- NB repeated explanation: accepted (see Neon NB).
- NB verification sentence: accepted (see Neon NB).
- NB test setup and numbered actions: accepted.
- NB Expected: accepted ("`install.sh` should refuse to install the unsigned commit. It asks the user to check for a "Good signature" from GPG, and that signature should cover the code it copies into dom0.").
- NB sha256 line into the fold: accepted.
- NB scope and disclosure: kept.
