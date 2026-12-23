# Batch 11: evidence records only

The eight cited logs exist. Of 91 nonblank excerpt lines, 89 match exactly and two omit trailing whitespace. These matches establish transcription, not independent reproduction. Do not count this report as a second technical review or use it to clear publication.

I checked `../QUBES-HARNESS-BATCH11/RESULTS.md` against the archived `work/*.log` files. I counted lines in order, allowing gaps between quoted lines. All eight entries have corresponding script files. I did not inspect or execute those scripts, inspect target functions or policies, determine affected releases, or grade severity. The preconditions below describe the reported setting, not verified requirements.

| lead_id | verdict | tag | r44_verified | r43_verified | harness_valid | precondition | duplicate_of | downgrade_or_correction |
|---|---|---|---|---|---|---|---|---|
| Q44-G-0148-01 | unassessed | unset | no | no | unknown | Local plugin test | unresolved | Excerpt shows one release heading. |
| Q44-G-0101-06 | unassessed | unset | no | no | unknown | Local timing sample | unresolved | Estimate differs from reference by one integer second. |
| Q44-G-0146-03 | unassessed | unset | no | no | unknown | Linux network namespace | unresolved | Namespace output is not a stock Qubes result. |
| Q44-G-0160-01 | unassessed | unset | no | no | unknown | Test D-Bus session | unresolved | Environment records do not identify the qube that opened a file. |
| Q44-G-0163-04 | unassessed | unset | no | no | unknown | Postinstall event test | unresolved | Call records are not process completion records. |
| Q44-G-0164-03 | unassessed | unset | no | no | unknown | Local GnuPG test | unresolved | A logger transcript is not a screenshot. The batch lists r43 as unknown. |
| Q44-G-0152-02 | unassessed | unset | no | no | unknown | Mount namespace | unresolved | Local output does not show a remote recipient. |
| Q44-G-0105-03 + Q44-G-0111-02 | unassessed | unset | no | no | unknown | Combined device tests | unresolved | Retain both IDs and the batch's prior-work caveat. |

`no` under verified means not independently checked, not unaffected. `unassessed` is a hold, outside the five technical verdicts. No entry has a severity tag.

## Prior records

I searched `../qubeswave/history.tsv` and the text files under `../qubeswave/ref/tracker/` for the nine exact IDs. None matched. The tracker search skipped 75 binary files. I also searched history and Markdown under `advisories/`, `proofs/`, `docs/` and `audit/phase1/` (all seven Markdown files) for the names below. These are case-sensitive references, not a determination of equivalent behavior or upstream intent. A missing string does not establish novelty.

## Excerpts and corrections

Line ranges refer to `RESULTS.md` and its named logs. Tracker paths are relative to `../qubeswave/ref/tracker/`.

### 3. dnf-plugin-downloadurl

Lines 78–87 match `lead03_downloadurl.log:1–6,10–13`. The quoted block starts with r44 and contains no r43 heading. Describe it as an excerpt, not evidence for both releases. I found no literal `dnf-plugin-downloadurl` in the name search.

### 4. GetRandomizedTime

Lines 92–97 match `lead04_getrandomizedtime.log:1–5,7`. The log reports a difference of −0.964 seconds, or −1 when comparing the two integer values. Calling this exact recovery contradicts the quoted numbers. `GetRandomizedTime` occurs in three proof documents, including `proofs/QubesOS__qubes-core-admin__features-request-limit/README.md:40,56`.

### 5. setup-ip

Lines 102–116 correspond to `lead05_setup_ip.log:26–27,31,34–39,47,49,53,56,58–59`. Report lines 105 and 112 drop one trailing whitespace character each from log lines 34 and 49. The batch describes a Linux network namespace, not an installed Qubes template. `network/setup-ip` appears in `advisories/03-community-vpn-guides-leaks/01-HIGH-forum-vpn-netvm-guides-leak-audit.md:32`.

### 7. XDG

Lines 137–146 match `lead07_xdg_dbus.log:1,3–5,7–9,11–13`. The excerpt records environment values for three modes. It does not record a document opening in a particular qube. I found no literal `qubesagent/xdg.py` in the name search.

### 8. Template postinstall

Lines 151–156 reproduce all six lines of `lead08_template_postinstall.log`. The two release headings and recorded calls are present. A list of calls does not document subprocess completion, elapsed time or a hang. I found no literal `on_template_postinstall` in the name search.

### 9. GpgImportKey

Lines 161–172 match `lead09_gpg_import.log:5,17,37–39,41,43,49–51,54,63`. The batch describes a logger, not an observed graphical dialog. Its r43 field is unknown, not negative. `GpgImportKey` appears at `history.tsv:225,270` and `docs/audits/exp-u45-2026-12-14.md:14,37`.

### 11. RestoreById

Lines 194–207 match `lead11_restorebyid.log:3,5,7,11,13,16,18–19,24,26,31–32,44,46`. The excerpt records local output and a process snapshot, not a recipient-side transcript or a duration measurement. `RestoreById` appears at `history.tsv:144`, `audit/phase1/core-agent.md:7,176,184` and `advisories/02-outside-threat-model-worth-fixing/02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md:163`.

### 12. Admin and PCI

Lines 214–231 match `lead12_admin_pci.log:1–7,9–19`. This block quotes r44. The following sentence about r43 is a separate assertion, not part of the quotation. The excerpt lists calls, not a hardware inventory before and after. The batch cites a withdrawn record for part of the admin entry; the cited file exists. The name search included `H05A-04` and `qubes/ext/pci.py`. Neither a shared filename nor that partial citation settles both IDs.
