# Audit Summary — Chunk Q44-G-0095

- **Chunk:** `Q44-G-0095` (`r44`, class `G`, 701 lines)
- **File:** `qubes-core-admin/qubes/device_protocol.py:873-1573`
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger verification:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0095 LEDGER.tsv` -> `OK Q44-G-0095 rows=47` (exit 0)

## Exact Function Verdict Counts (`LEDGER.tsv`)

| Category | Count |
|---|---:|
| Total functions | 47 |
| `clean` | 42 |
| `lead` | 4 (representing 3 distinct leads in `FINDINGS.md`) |
| `unreachable` | 1 (`DeviceInfo.subdevices`, lines 1114-1129) |
| `not-built` | 0 |

## Leads Grouped by Confidence (`FINDINGS.md`)

### High (0)
- None.

### Medium (3)
- `LEAD Q44-G-0095-01` (`qubes-core-admin/qubes/device_protocol.py:918`, `DeviceInterface.matches`): Length-mismatch fail-open and case-sensitive matching let a compromised USBVM bypass `dest.devices_denied` (including catch-all `u******` and `*******` rules via >6-hex-char encodings and lowercase `u0b****`/`u0e****`/`ue0****` rules via uppercase hex) during manual attach. Same code in `r43`.
- `LEAD Q44-G-0095-02` (`qubes-core-admin/qubes/device_protocol.py:1163`, `DeviceInfo.serialize`): Concatenating unvalidated variable-length `DeviceInterface` reprs into `interfaces='...'` lets a compromised USBVM degrade client `DeviceInfo.deserialize` into `UnknownDevice` (7-hex-char interface) or smuggle spoofed 7-char interface boundaries (13-hex-char interface splitting into two client interfaces while dom0 treats it as one). Same code in `r43`.
- `LEAD Q44-G-0095-03` (`qubes-core-admin/qubes/device_protocol.py:1533` & `1444`, `DeviceAssignment._deserialize` + `DeviceAssignment.frontend_domain` setter): Unstripped `frontend_domain` in `untrusted_payload` for `admin.vm.device.<devclass>.Assign` / `Attach` triggers an unscoped `app.domains[frontend_domain]` lookup before `fire_event_for_permission()`, creating a cross-scope VM-name existence oracle via `ProtocolError(KeyError)` and letting a scoped Admin API caller store a forged `frontend_domain` on `self.dest`. Same code in `r43`.

### Low (0)
- None.
