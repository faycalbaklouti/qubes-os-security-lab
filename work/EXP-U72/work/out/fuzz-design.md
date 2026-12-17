# rpmcanon coverage-guided differential campaign: design and controls

Target: `qubes-rpm-oxide` 0.2.9 (commit 7d453a28; the same commit on `main` and `release4.3`), the code that
`qubes-receive-updates` runs first on every file the UpdateVM sends (`rpmcanon --allow-old-pkgs`) and that
`qvm-template` runs on every template download.

Environment: a Fedora 41 container on the aws lab host with dom0's exact `rpm-4.20.1-1.fc41`,
`rpm-libs-4.20.1-1.fc41` and `rpm-sequoia-1.7.0-5.fc41`, rustc 1.102.0-nightly (2026-12-16), cargo-fuzz 0.13.2,
libFuzzer with AddressSanitizer on the Rust code, debug assertions and overflow checks on (`cargo fuzz build -a`).
librpm and rpm-sequoia are the system libraries, not instrumented. The key database holds the Fedora 41 primary key
(`e99d6ad1`) and the Qubes OS Release 4.3 key (`7f3fada4`).

Targets (all call the same library function the `rpmcanon` binary calls, `rpm_writer::canonicalize_package`, with
`qubes-receive-updates`' options: old packages allowed, weak hashes refused):

| Target | Input | What it reaches |
|---|---|---|
| `canon_full` | a whole package file | lead, signature header, OpenPGP packet parsing, main-header framing, payload hashing |
| `canon_splice` | one selector byte plus everything before the main header | the bytes an UpdateVM controls without a key (lead, signature header, padding) in front of a real signed main header and payload, so mutated inputs still verify and the accept path runs often |
| `sigpkt` | one OpenPGP signature packet | rpmcanon's own parser and librpm's `pgpPrtParams` through `RawSignature::parse`, which asserts that both agree |

Seeds: 8 real signed packages under 10 KB (Fedora 41 `updates`: adwaita-fonts-all, ektype-baloo-2-fonts-all,
gpgverify, twr-mint-mono-fonts-all; Qubes R4.3 `current`: anaconda 1000:41.35-3, dummy-backlight-dom0,
qubes-mgmt-salt-dom0-formulas, qubes-mgmt-salt-shared-formulas), the Fedora 33 `lua` package from rpm-oxide's test
data (untrusted key), the 14 signature packets of those packages and rpm-oxide's two test signatures, and a small
dictionary of RPM magic values and signature tag numbers.

Oracle, applied to every distinct accepted output (`oracle.py`):

1. `rpmkeys -K --define '_pkgverify_level all' --define '_pkgverify_flags 0x0'` with the same key database accepts
   the rewritten package (`digests signatures OK`);
2. the real `rpmcanon` binary, built from the same source, accepts the same input and writes the same bytes;
3. the header digest librpm finds in the output equals the SHA-256 of the main header rpmcanon verified;
4. the package librpm sees in the output (NEVRA) is the one in the input.

A second check runs `rpmcanon` and `rpmkeys -K` on every input left in the evolved corpora and counts where they
disagree. `variants.py` compares each accepted output with the canonical output of its unmodified seed and names the
bytes that differ.

Controls run before the campaign: the 8 trusted seeds are accepted and pass the oracle, the untrusted-key package is
rejected by both tools, and an accepted output with one payload byte flipped is flagged by the oracle.
