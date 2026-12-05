# Split-GPG2 and the signing helper: small gaps in what the vault accepts

| | |
|---|---|
| **Severity** | LOW |
| **Why this is not a security bulletin** | None of these lets a client qube use or read your keys beyond what you already allow. They affect what a prompt shows, how much memory the vault uses, and one kind of dom0 `deny` rule. The two reviewers disagree on whether they count as inside the threat model; both rate them LOW. |
| **How it was proven** | pytest for Split-GPG2 and a shell test for the signing helper, failing before the fix and passing after. Not reproduced on the live Qubes lab. |
| **Hostile review** | Covered by the first and second reviews ([`verification/01`](../../verification/01-fable-5-2-adversarial-qsb-review.md), [`verification/02`](../../verification/02-gemini-4-carbon-c-boundary-review.md)). |
| **Fix** | [`qubes-app-linux-split-gpg2.patch`](../../patches/qubes-app-linux-split-gpg2.patch), [`qubes-app-linux-gpg-sign.patch`](../../patches/qubes-app-linux-gpg-sign.patch). **Strict-`git am`-verified successors (5 December 2026):** `gpg-sign` → [`pass2-unified/qubes-app-linux-gpg-sign-main.patch`](../../patches/verified/post-saturation/pass2-unified/qubes-app-linux-gpg-sign-main.patch) (identical `git patch-id`; gcc/clang `-Werror` + ASan/UBSan); Split-GPG2 → commit 1/2 of [`saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-split-gpg2-main.patch`](../../patches/verified/saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-split-gpg2-main.patch) (rebased, with the one-line `mypy --strict` fix of 5 December), then [`p5-ipc-userspace/qubes-app-linux-split-gpg2-main.patch`](../../patches/verified/post-saturation/p5-ipc-userspace/qubes-app-linux-split-gpg2-main.patch) (`GENKEY` duplicate `--timestamp=`). The older `qubes-app-linux-split-gpg2.patch` still has the bare `dict` annotation that fails upstream CI's `mypy --strict`. |

## Plain-English summary

Split-GPG2 is the newer way to keep GnuPG keys in a vault qube. It sits between client qubes and the key agent and filters what clients may ask for. A separate small helper, `qubes-gpg-signer`, lets a qube request a signature with one specific key. Both had minor gaps.

These are separate from the two more serious bugs in classic Split-GPG, which are described in [their own advisory](07-LOW-split-gpg-vault-crash-and-trust-poisoning.md).

## What goes wrong

| Component | What | Effect |
|---|---|---|
| Split-GPG2 | Key descriptions containing `:` or `\` are decoded wrongly. | The text shown in the vault's confirmation prompt can be garbled. |
| Split-GPG2 | The list of allowed elliptic curves is skipped for one curve flag when key generation is allowed. | A client allowed to generate keys could request a curve outside the list. |
| Split-GPG2 | The vault does not wait for a client to read its replies. | A client that never reads can make the vault process use more and more memory. |
| Split-GPG2 | After one request is rejected, further requests already sent on the same connection are still processed. | They could still raise prompts in the vault. |
| Split-GPG2 | Very long user IDs made the request fail. | Usability only; it failed safely. |
| Signing helper | Lower-case key fingerprints were converted to upper case after dom0 had already made its policy decision. | A dom0 `deny` rule written for one spelling of a fingerprint could be sidestepped with the other. Rules that list what is allowed are not affected. |

## Fix and how it was tested

| Patch | Commit | Recorded testing ([`patches/split-gpg-evidence.md`](../../patches/split-gpg-evidence.md)) |
|---|---|---|
| [`qubes-app-linux-split-gpg2.patch`](../../patches/qubes-app-linux-split-gpg2.patch) | `aea6c77`, 2 files | Recorded for the first version (`dcb9db5`) |
| [`qubes-app-linux-gpg-sign.patch`](../../patches/qubes-app-linux-gpg-sign.patch) | `af069f3`, 4 files | Recorded for this commit |

Things a maintainer should know:

- The first review found that the first Split-GPG2 patch logged an error and closed the connection twice at the end of every normal session. The published patch is the reworked version.
- The signing helper now refuses lower-case fingerprints (exit code 16) instead of converting them. Upstream documents the old conversion in the code, so callers that send lower case will need to change.

## Technical details

| Item | Location |
|---|---|
| Description decoding | `splitgpg2/__init__.py:873` |
| Curve check | `splitgpg2/__init__.py:1283` |
| Reply back-pressure | `splitgpg2/__init__.py:647` |
| Requests after a rejection | `splitgpg2/__init__.py:436` |
| Long user IDs | `splitgpg2/__init__.py:849` |
| Fingerprint case | `qubes-gpg-signer.c:98-100` |

Original first-pass audit notes: [`audit/phase2/split-gpg.md`](../../audit/phase2/split-gpg.md).
