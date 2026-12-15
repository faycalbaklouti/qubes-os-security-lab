# arkenoi/qubes-win-idd-driver#10 (judge: CJ-TR2d, 12 Dec ~12:25 UTC)

Live body read just before the edit (updated 11:17Z, no comments). Problems for a reader: the only evidence was
harness runs (parser, Xvfb), while #11 has a live bare-metal dom0 run; "copying vault's private volume" was stated as
verified but never run; "Opening a PR" was stale; and the parser fold held 8 runs, most of them for fix variants
(including an intermediate `v1-subf6` that FAILs legit checks), which confuses an issue about the bug on main.

Applied: the planned item 1 and 2 wording (volume copy marked as not run; item 2 now states the impact), the live
2-row table on main (checked against out-base/run.log at 9241de6: A2 `shell in e2e-l7-victim as user`, C1
`title-fallback(no _QUBES_VMNAME) ... dom0 notes about e2e-l7-shot`), one full-screen dom0 capture (checked by eye:
whole 1024x768 screen, the dom0 window is visible) with a link to the returned window PNG, and the record link.
Changed beyond the plan: "Opening a PR ..." -> "... are in #11"; the parser fold now shows only the two runs of the
policies on main (full file still linked), so fix-variant results stay in #11; one intro line "Earlier runs outside dom0"
instead of repeating that in both fold summaries. Xvfb fold kept as is (short).

Edit: one PATCH at 12:25:30Z, 11191 -> 6649 chars, 2 folds balanced, disclosure line last.
