# Batch 11: transcription check only

Of 91 lines quoted in the eight selected excerpts, 89 match the saved logs exactly. The other two omit one trailing space each. All 91 appear in order if those spaces are ignored. Only entry 8 quotes its entire log.

This is a partial records check, not a finding review. `not-assessed` is a missing verdict, not a sixth classification. `unknown` means the check was not performed. The flags do not say whether a release is affected. No source behavior, test validity, preconditions, impact or equivalence to earlier findings was assessed. No harness was run.

| lead_id | verdict | tag | r44_verified | r43_verified | harness_valid | precondition | duplicate_of | downgrade_or_correction |
|---|---|---|---|---|---|---|---|---|
| Q44-G-0148-01 | not-assessed | ungraded | unknown | unknown | unknown | unknown | unknown | 10/10 exact, first section only |
| Q44-G-0101-06 | not-assessed | ungraded | unknown | unknown | unknown | unknown | unknown | 6/6 exact, one line omitted |
| Q44-G-0146-03 | not-assessed | ungraded | unknown | unknown | unknown | unknown | unknown | 13/15 exact, two trailing spaces omitted |
| Q44-G-0160-01 | not-assessed | ungraded | unknown | unknown | unknown | unknown | unknown | 10/10 exact, second header omitted |
| Q44-G-0163-04 | not-assessed | ungraded | unknown | unknown | unknown | unknown | unknown | 6/6 exact, entire log |
| Q44-G-0164-03 | not-assessed | ungraded | unknown | unknown | unknown | unknown | unknown | 12/12 exact, release annotations outside excerpt |
| Q44-G-0152-02 | not-assessed | ungraded | unknown | unknown | unknown | unknown | unknown | 14/14 exact, noncontiguous |
| Q44-G-0105-03 + Q44-G-0111-02 | not-assessed | ungraded | unknown | unknown | unknown | unknown | unknown | 18/18 exact, first section excerpted |

## Line references

All paths below are relative to `<lanes>/QUBES-HARNESS-BATCH11/`. Numbers on the left refer to `RESULTS.md`; numbers on the right refer to `work/`. The comparison used whole lines in sequence, excluding line endings and Markdown fences. It did not compare the prose in the summary table.

3. `RESULTS.md:78–87` matches `lead03_downloadurl.log:1–6,10–13`. The second section starts at line 14 and is not quoted. The sections have different lengths.

4. `RESULTS.md:92–97` matches `lead04_getrandomizedtime.log:1–5,7`. Both release labels occur on line 1. The final quoted line does not immediately follow the preceding one in the log.

5. `RESULTS.md:102–116` corresponds to `lead05_setup_ip.log:26–27,31,34–39,47,49,53,56,58–59`. Report lines 105 and 112 omit a final ASCII space present on log lines 34 and 49, respectively. No other characters differ.

7. `RESULTS.md:137–146` matches `lead07_xdg_dbus.log:1,3–5,7–9,11–13`. The excerpt includes the first file comparison but not the second one on line 2.

8. `RESULTS.md:151–156` matches `lead08_template_postinstall.log:1–6` without gaps. The two lines following each heading are identical across the two sections.

9. `RESULTS.md:161–172` matches `lead09_gpg_import.log:5,17,37–39,41,43,49–51,54,63`. Line 4, outside the excerpt, reads `r43 split-gpg dir exists: NO`. This records the log's wording, not an independent check of the release.

11. `RESULTS.md:194–207` matches `lead11_restorebyid.log:3,5,7,11,13,16,18–19,24,26,31–32,44,46`. In particular, the two final quoted lines are separated by one unquoted line in the original.

12. `RESULTS.md:214–231` matches `lead12_admin_pci.log:1–7,9–19`. The two headings are on lines 1 and 20. Lines 2–19 and 21–38 are identical as text. The two IDs belong to one entry.

## Identifier check

None of the nine literal IDs appeared in `<lanes>/qubeswave/history.tsv` or the text search of `<lanes>/qubeswave/ref/tracker/`. The recursive search included `advisories/`, `audit/phase1/`, `audit/phase2/`, `audit/tcb/`, `docs/`, `proofs/`, `work/` and `patches/`. The search tool reported 131,324 files searched in the tracker and 75 binary files skipped. It ignored `.gitignore` rules. A record with another ID or no ID would not match this check.
