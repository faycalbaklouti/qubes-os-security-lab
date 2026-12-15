# Rudd-O/qubes-pass: ruddo.PassRead hides pass/gpg failures (exit 0)

Recommendation: SUBMIT as PR only (one-line fix; no separate issue). `[low priority]` tag: yes. Functional bug, no security impact.

## Facts
- Upstream `https://github.com/Rudd-O/qubes-pass`, branch `master`, HEAD `528bff5e61d985011418955de5f68c18856a7e51` (2023-08-06). Same SHA as the audit; no commits since. The maintainer is active on other repos (qubes-shared-folders, Sep 2026), and this repo has one open issue (#15, 2022) with no reply. Expect a slow response.
- Bug: `etc/qubes-rpc/ruddo.PassRead` `get` branch: `ret=0 ; pass -- "$entry" 2> "$tmp" || ret=$?` ... `cat "$tmp" >&2; exit $?` exits with cat's status.
- Duplicates: none in 15 issues/PRs.

## Impact
`qvm-pass get` / `qvm-pass ENTRY` returns 0 with empty stdout when decryption fails (missing key, removed smartcard, cancelled pinentry). Scripts can't detect the failure. With `-c`/`-q` the client already fails, but with a misleading "no password" message. Same-user, same-workflow functional bug; nothing crosses a qube boundary.

## Verification (tier: container, real pass + gpg; qrexec stand-in = feeding base64 stdin exactly like `send_args()`)
`tests/qubes-pass-test.sh`, Debian 12 container. `logs/pre.log`: decrypt failure exits 0 (FAIL). `logs/fix.log`: exits 2, good entry and missing entry (exit 8) unchanged (ALL PASS). `bash -n` OK.

## Patch
`patch/0001-PassRead-return-the-exit-status-of-pass-not-of-cat.patch` (1 line).

## Rest of advisory-56 qubes-pass items (not sent)
Path validation with `set -f`, `PASSWORD_STORE_CLIP_TIME`, Python 3 newline strip, non-ASCII GPG UIDs, dotted VM names: hardening or compatibility without a demonstrated cross-qube effect, and the v1 patch was large (+3/-3 fixup already needed once). Keep tracker-only; sending them would be a big unrequested rewrite.
