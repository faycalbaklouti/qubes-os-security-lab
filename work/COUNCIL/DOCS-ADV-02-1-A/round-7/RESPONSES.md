# Round 7 answers, part A (pages 01 to 10), DOCS-ADV-02-1, written 15 Dec 2026 by Claude Opus 5.5

Round 7 part A was incomplete. Gemini 4 Neon and Gemini 4 Carbon answered, both "ready" with no blocking point. GPT 6.3 Astra returned only an opening line, so the second model family is missing, and the round is repeated as round 8. Keys: N = Gemini 4 Neon, C = Gemini 4 Carbon.

`git diff --shortstat` of the tracker clone against the base after these changes: `22 files changed, 3234 insertions(+), 1006 deletions(-)` (before: 3233 and 1005).

- N, C (08, the round-6 blocking point): confirmed resolved by both. No change.
- N, C (03, "A collision does happen" pairs a noun with a happening verb, W2 and W3): fixed: "When one `qubesctl` call targets two app qubes in parallel and their names share their first 21 characters, their management disposables do collide. The second target then fails with `already exists`, and the first one is applied correctly." Source: t6 proof (the management disposable is named `disp-mgmt-<target>` cut to 31 characters; the same-class pair fails with "VM disp-mgmt-... already exists").
- N (08, the proof link sat on the sentence about commit 1, whose facts come from the patch file): fixed. The link now ends the sentence about the separate fix: "It backports `8f36bde2b2a1`, adds the offset, and passed under both Intel VMX and AMD SVM ([proof][proof-subpage]). Commit 1 of this series adds only the offset and was not booted."
- N (10, "The bugs it covered" reaches back past the verdict sentence): fixed: "The bugs the check covered are in the Linux frontend drivers, `pciback` and `qvm-usb`."
- C (08, "The fold gives", W3): fixed: "The fold lists the code location of each item."
- C (S2 on unchanged sentences): fixed on 01 ("After the only rule of the template was set to `drop`, both disposables preloaded before the change still reached the test server.", trace 09 as for the lead), 02 ("Three narrower defense-in-depth bugs remain open upstream as non-QSB issues in `qubes-core-admin` and `qubes-core-admin-client`:") and 10 ("With the shipped helper domain, when a 4-byte write moved a device register window, the move took effect only after the guest rewrote the command register.", the same form as the section above it). Kept: the CPU model list of 08, which the round-5 arbiter kept.
- C (10, "## Am I affected?" followed by "## Who is affected"): fixed like page 09. The heading is "Affected versions", with the base anchor `who-is-affected` kept inline.
- C (W11 in the Fix and Technical details sections): kept as the round-5 arbiter ruled.
- C (text decisions 1 to 4, trade-offs 1 to 4, D2.6 not applying to tracker advisories): agreed. No change.
