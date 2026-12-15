# DOCS-ADV-01, part E, round 6 (prose): answers to every point

Part E covers the eight pages of `advisories/retracted/`. Round 6 had two valid critiques: GPT 6.3 Astra (3 blocking points) and Gemini 4 Carbon (verdict "ready", no blocking points). Gemini 4 Neon timed out at 900 s. Every point was checked against its source before the change. The fixes were written by Claude Opus 5.5 on 15 December 2026, between 15:45 and 16:40 UTC.

## GPT 6.3 Astra, blocking

1. RETRACTED-19, "That claim is retracted as well". Fixed. The old page said "This retraction does **not** cover `H05A-05`". Ledger 08 rates that finding `CONFIRMED_NON_QSB`, MEDIUM. RETRACTED-03 retracts only the unassisted chain. New text: "This retraction does not cover a separate claim about `tag-created-vm-with` after a paranoid restore, which was assessed under qubes-issues#11317. Its own page retracts only the unassisted escalation chain. The narrower defect in tag handling stays documented there and in `02-MEDIUM`."
2. RETRACTED-00c and RETRACTED-00f, "no result from a patched hypervisor". Fixed. The old leads said "no ... patched-hypervisor result was demonstrated for this report". The rewrite had made that read as if no patched hypervisor ever ran, which conflicts with Trace 32 and the `11327-07` exception. New lead on both pages: "Retracted. The live tests did not demonstrate what this report claimed: no guest triggered a host panic or memory corruption on a real Xen." The next sentence already says the old wording "did not rest on a test from a guest against a real Xen before and after a fix". The table row: "None, except for `11327-07`. Trace 33 verified it after the fix with the sequence of Trace 23." This follows the trace index ("Booted-`xen.gz` `#11325` & `#11327` (`07`) post-fix verification: `Trace 23` sequence ...").
3. RETRACTED-00b, "before the lab host went offline". Fixed. The old page said "before AWS host SSH went offline". New text: "before SSH access to the lab host stopped working."

## GPT 6.3 Astra, non-blocking

1. README line 3. Accepted: "This audit did not demonstrate the security impact originally claimed on any of these pages." It no longer reads as if the later bulletin QSB-126 were wrong.
2. README, "closed by this audit" and "a restricted GUI qube". The second was accepted ("a restricted interface qube", as on RETRACTED-19). The first was rejected. It is accurate and says who closed the issues, and Qubes labels them "R: self-closed". "The reporter" is the same account and would need explaining.
3. README, "No default-install leak." Accepted: "No leak was demonstrated on a default installation."
4. "The analysis files them under". Accepted on every page that had it, in this part and in parts A to D: "The analysis classifies them as ...".
5. RETRACTED-06 line 3. Accepted: "The test showed no real VPN, IP or DNS leak and did not establish a security issue on default installations."
6. to 9. Layout, retraction details, scope and attribution. Kept, as recommended.

## Gemini 4 Carbon, non-blocking

1. The decisions across the folder. Kept.
2. README, "GUI qube" against "interface qube". Accepted, see GPT 2.
3. RETRACTED-00f, the possessive on the audit. Accepted: "On 12 December 2026 the check of Xen advisories in this audit reached XSA-551."
4. RETRACTED-00c, `#` before patch names in the fold. Accepted: "The second combines `11327-09`, `11327-02` and `h10-02`".
5. Internal review labels. Accepted for RETRACTED-03: "The blockers raised against earlier versions are resolved." Accepted in another form for RETRACTED-00b. "Round 2" names a revision of the patch series (the `p3-qemu-902` README marks its round-2 changes), so the fold now says "the round-2 version of the `p3-qemu-902` series".
6. RETRACTED-00c, "not mailed yet". Accepted: "RFC patches for `11327-02` and `11327-09` were prepared but not mailed." No queue item mentions them.
7. RETRACTED-00b, `11326d`. Accepted, from the patch index: "Its `11326d` is a separate hardening patch for `xen_pt` and USB in QEMU 9.0.2, outside the four defects above."
8. RETRACTED-00f, caveats for `11327-07` and `11327-08`. Rejected. Neither caveat was on the old page. The page lists `11327-08` by its populate-on-demand half, which stands. RETRACTED-00c keeps the reduced claim for the L1-superpage half. The page says the six defects were unpatched in the source of `xen-hypervisor-4.19.6-6`, and a later staging commit doesn't change that.
9. RETRACTED-03, `11317c` with `11317d`, and qubes-core-admin#1011. The first was accepted, from the patch index ("deploy together with `11317d`"): "`11317c` and `11317d` must be applied together. The patch index says so and has the logs." The second was rejected as out of scope. It is about a different upstream pull request and was not on the old page.
10. RETRACTED-06, the model line. Accepted. Ledger 08 records this finding (row `H12-04`, hunter `h12-net-fw-whonix`, verifier `v12-net-fw-whonix`). The line now names the third-pass pairing, as RETRACTED-03 and RETRACTED-19 do.

CHOICE: both critics chose the plan's option. Nothing else changes.

Written by Claude Opus 5.5.
