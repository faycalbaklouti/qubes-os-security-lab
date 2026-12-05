# Opt-in `split-ssh` opcode filtering, `qvm-convert-pdf` password re-encryption guard, `qubesimgconverter` path handling, and `qubes-video-companion` QubesDB hardening (non-QSB)

> **Non-QSB scope & verification summary:** `qubes-app-linux-split-ssh` and `qubes-video-companion` are opt-in packages not installed by default; `qubes-pdf-converter` (`2.2.1`) and `python3-qubesimgconverter` (`4.3.19`) are installed by default, and their verified bugs are defense-in-depth / correctness issues (`01-opus` confirmed a compromised PDF DispVM already holds the PDF password and plaintext). All 5 patch series covered here passed deterministic pre-fix FAIL -> post-fix PASS suites plus round-1 `gemini-4-carbon` hostile review and round-2 rebuild verification ([build summary](../../verification/verified-patches/frontiers/build-converters-pw-SUMMARY.md), [`11-opus`](../../verification/verified-patches/frontiers/11-opus-hostile-review-qmgr-and-advisories-32-36.md); `claude-fable-5-2` review unavailable).

In plain English: (1) opt-in `qubes-app-linux-split-ssh` connects client qubes directly to the SSH vault's local `ssh-agent` socket via `socat`, allowing a compromised client qube in a shared SSH vault to **deny SSH authentication to every other client qube sharing that vault** (via wipe/lock) or **inject an attacker-controlled key into the shared `ssh-agent`**; (2) `qvm-convert-pdf --password=...` skips re-encrypting the output if a compromised DispVM replies with a `VIDEO ` header; (3) `qvm-convert-img` misparses local filenames containing `:` or starting with `-`/`+`; and (4) opt-in `qubes-video-companion`'s `dom0` extension raises `RecursionError`/`ValueError`/`UnicodeDecodeError` in unit tests on malformed QubesDB webcam entries (live `qubesd` impact not tested) and fails on auto-attach due to a method-name typo.

| | |
|---|---|
| **Finding IDs** | `SSH-01`, `SSH-02`, `PDF-01`, `PDF-04`, `PDF-05`, `IMG-01`, `IMG-02`, `QVC-01`, `QVC-03`, `QVC-04` |
| **Classification** | **Outside QSB bar (`02-outside-threat-model-worth-fixing`, MEDIUM opt-in / LOW-MEDIUM default defense-in-depth)** |
| **Verification** | `70/70` OpenSSH 9.9 & 10.2 end-to-end checks (`split-ssh`), `111/111` `pytest` + real `pdfinfo` (`pdf-converter`), `22/22` tests across GraphicsMagick 1.3.42/1.3.45 (`imgconverter`), `22/22` `pytest` (`qubes-video-companion`, plus GStreamer 1.28.9 odd-dimension check verified by `05-gemini`), `pylint 10/10` |
| **Hostile reviews** | [`01-opus`](../../verification/verified-patches/frontiers/01-opus-hostile-verdict-lanes-1-2-3.md), [`05-gemini`](../../verification/verified-patches/frontiers/05-gemini-hostile-review-converters-pw.md), & [`11-opus`](../../verification/verified-patches/frontiers/11-opus-hostile-review-qmgr-and-advisories-32-36.md) (revised commits verified by build/test matrix; no second Gemini pass or Fable review). |
| **Verified patches** | [`qubes-app-linux-split-ssh-main.patch`](../../patches/verified/frontiers/qubes-app-linux-split-ssh-main.patch), [`qubes-app-linux-pdf-converter-main.patch`](../../patches/verified/frontiers/qubes-app-linux-pdf-converter-main.patch), [`qubes-linux-utils-imgconverter-main.patch`](../../patches/verified/frontiers/qubes-linux-utils-imgconverter-main.patch) ([`r43`](../../patches/verified/frontiers/qubes-linux-utils-imgconverter-r43.patch)), [`qubes-video-companion-main.patch`](../../patches/verified/frontiers/qubes-video-companion-main.patch) |

## Summary of verified defects & fixes

1. **Opt-in `qubes-app-linux-split-ssh` (`b7082e9`):**
   - `qubes-rpc/qubes.SshAgent:35` (`exec socat - "UNIX-CONNECT:$sock"`) exposes `ssh-agent` as an unrestricted local UNIX socket, allowing a compromised client VM in a shared `split-ssh` vault to deny SSH authentication to every other client qube sharing that vault or inject an attacker-controlled key into the shared `ssh-agent` via `SSH_AGENTC_REMOVE_ALL_IDENTITIES` (`19`), `SSH_AGENTC_LOCK` (`22`), `SSH2_AGENTC_ADD_IDENTITY` (`17`), or `SSH_AGENTC_ADD_SMARTCARD_KEY` (`20`; OpenSSH 9.9+ checks PKCS#11 symbols before retaining `dlopen` handles, so arbitrary non-PKCS#11 library execution is **not** claimed on OpenSSH 9.9+). `src/start-agent:25` also runs `install -d -o "$USER"` as `root` inside `$USER_HOME`.
   - **Fix & PKCS#11 caveat:** Create `$KEYDIR` as `$USER`, pass `-P ""` to `ssh-agent`, and replace raw `socat` with a strict Python protocol filter allowing only `SSH2_AGENTC_REQUEST_IDENTITIES` (`11`), `SSH2_AGENTC_SIGN_REQUEST` (`13`), and `session-bind@openssh.com` (`27`, preserving `ssh-add -h` destination-constrained keys). **Important behavior change:** `-P ""` also disables loading PKCS#11 smartcards locally inside the SSH vault itself (the Python message filter alone already blocks opcode `20` from client qubes, so users who load hardware PKCS#11 keys inside the vault should omit `-P ""` from `start-agent`).
2. **`qubes-app-linux-pdf-converter` (`655ef2e` / `v2.2.1`):**
   - `client.py:691-735` accepts a `VIDEO ` header even when `self.password` is non-empty, skipping `_reencrypt()` (`not isinstance(self.base, VideoOutput)`) and saving unencrypted `.trusted.ogv` output next to the encrypted PDF. Also fixes newline injection in `--password`, uncancelled setup task on header failure, `BatchEntry` vs `Task` cancel in `server.py:477`, and multiline `/Title` `Pages:` parsing in `PdfRenderer.page_count()`. *(A draft cumulative raw-RGB cap was dropped after `05-gemini` showed it aborted legitimate >411-page A4 PDFs.)*
3. **`qubes-linux-utils` `qubesimgconverter` (`4.3.19`):**
   - Upstream `get_through_dvm()` (`__init__.py:304-306`) split `filename` on `:` unconditionally and passed filenames starting with `-`/`+` to GraphicsMagick without `./`; the patch **now** checks `os.path.exists(filename)` before splitting `filetype:filename`, validates `filetype` against `^[A-Za-z0-9+-]+$`, and prefixes `./` via `os.fsdecode()` (`IMG-03` was refuted because upstream `test_21` intentionally tests `png:path` output specifiers from trusted callers).
4. **Opt-in `qubes-video-companion` (`b9a06e9`):**
   - Fixes `attach_and_notify()` (`on_device_attach_webcam` -> `on_device_pre_attach_webcam`), hardens `dom0` `WebcamDevice` QubesDB parsing against self-parent `RecursionError`, missing-`:` `ValueError`, non-ASCII `formats` `UnicodeDecodeError`, and prefix-matched `port_id` lookups (`f"/webcam-devices/{port_id}/"`, unit-tested; not tested against a live `qubesd`), exits nonzero on invalid sender `port_id`, and loop-reads the 6-byte stream header while keeping odd screen-share dimensions working.

## Am I affected? & Safe workarounds

```bash
# Check installed packages in an AppVM (or dom0 for qubes-video-companion & qubes.SshAgent policy):
rpm -q qubes-app-linux-split-ssh qubes-pdf-converter python3-qubesimgconverter qubes-video-companion 2>/dev/null || \
dpkg -l qubes-app-linux-split-ssh qubes-pdf-converter python3-qubesimgconverter qubes-video-companion 2>/dev/null
# In dom0 (if using split-ssh):
grep -rn 'qubes\.SshAgent' /etc/qubes/policy.d/ 2>/dev/null || true
```

- **Workaround for opt-in `split-ssh` (until patched):** Use `ask` (not `allow`) for `qubes.SshAgent` in `/etc/qubes/policy.d/` and dedicate separate SSH vault qubes to untrusted client security domains so one client cannot lock or clear keys needed by another; verify with `qubes-policy-lint`.
- **Workaround for `qvm-convert-img`:** Prefix `./` when converting local files whose names contain `:` or start with `-`/`+` (`qvm-convert-img ./-photo.png out.png`).
