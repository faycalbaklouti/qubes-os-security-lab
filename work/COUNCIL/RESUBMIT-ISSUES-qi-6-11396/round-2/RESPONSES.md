# RESUBMIT-ISSUES-qi-6-11396, round 2 (prose): responses

Written by anthropic/claude-opus-5-5, 15 Dec 2026. Round 2 was incomplete: only GPT 6.3 Astra answered (Gemini 4 Neon and Gemini 4 Carbon timed out). Every GPT point is answered here; round 3 runs on the revised text.

## openai/gpt-6.3-astra

- B1, "Only Fedora-based vaults ... are affected" and "Fedora vaults only" overstate: accepted. The issue now says what the case needs and where it was reproduced: "This needs qubes-split-ssh, which isn't installed by default, and `.ssh-add-option` files in a vault with SELinux enforcing. I reproduced it on Qubes OS 4.3.2 in a vault based on `fedora-44-xfce`: ...". The README fix ends "Opt-in package, reproduced in a Fedora vault with SELinux enforcing."
- B2, `PROOF_URL` and the joint review: answered as out of scope for this lane, recorded in the queue item. The lane has no push rights, so it can't publish the README fix first; the 14 Dec queue format prescribes `PROOF_URL` for exactly this case. The queue item holds until (1) the README fix in proof-for-publish/tracker-fix is published and (2) the held PR #3 retitle carries the same new permalink; the judge then applies both edits together and runs the final check on both texts. CONSTRAINTS.md now states this for the critics.
- NB sentence 1: kept in the QSB "with access to" form; the access qualification is the point.
- NB "applies none of ... set for them": accepted ("The agent service ignores the confirmation requirements, destination limits and lifetimes of those keys").
- NB "so the user sees nothing": accepted, removed.
- NB fresh vault: accepted ("Take a fresh vault qube based on `fedora-44-xfce` with `qubes-split-ssh` installed and no keys for the agent `work` yet.").
- NB release repeated: accepted; "with qubes-split-ssh 1.1.0" is gone from the summary.
- NB one fold: kept.
- NB `[sec:mid]` on both items: kept.
- NB Neon credited: accepted; the line names GPT 6.3 Astra and Gemini 4 Carbon, the two critics with completed reviews of this item (round 1 Carbon, rounds 1 and 2 GPT).
- NB mechanical checks and the passive: noted.
