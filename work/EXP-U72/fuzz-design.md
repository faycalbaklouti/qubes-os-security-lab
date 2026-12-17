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
data (untrusted key), the 12 signature packets of those packages plus rpm-oxide's two test signatures (14 `sigpkt`
inputs), and a small dictionary of RPM magic values and signature tag numbers.

Oracle, applied to every distinct accepted output (`oracle.py`):

1. `rpmkeys -K --define '_pkgverify_level all' --define '_pkgverify_flags 0x0'` with the same key database accepts
   the rewritten package (`digests signatures OK`);
2. the real `rpmcanon` binary, built from the same source, accepts the same input and writes the same bytes;
3. the header digest librpm finds in the output equals the SHA-256 of the main header rpmcanon verified;
4. the package librpm sees in the output (NEVRA) is the one in the input. `oracle.py` records this but leaves it out of
   `oracle_ok`; it was counted separately after the campaign (`triage/triage_counts.py`), and `variants.py` checks the
   stronger property that the main header and payload equal those of the seed.

A second check runs `rpmcanon` and `rpmkeys -K` on every input left in the evolved corpora and counts where they
disagree. `variants.py` compares each accepted output with the canonical output of its unmodified seed and names the
bytes that differ.

Build fidelity: the `rpmcanon` binary from the signed `qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm` (Qubes 4.3 key
`7f3fada4`, binary sha256 `98d77f77...`, the same file a stock dom0 runs: perf2bm `/usr/bin/rpmcanon`, boot_id
`e9a577f1-113b-43c8-89f9-a1968ce39ff8`, `rpm -V` clean) and this lane's build from the same source gave the same
verdict and the same output bytes on all 903 inputs tried at 04:2x (every corpus entry of `canon_full` and
`canon_splice` plus the 337 accepted inputs collected by then; `shipped_vs_build.py`). The final run at 05:54Z gave
the same on all 1,486 inputs (579 corpus inputs and 907 accepted ones).

Random differential (`random_diff.py`, 20,000 inputs): random bit, byte, word, insert and delete mutations of the 8
trusted seeds, half limited to the bytes before the main header, run through the shipped `rpmcanon` and
`rpmkeys -K` (`_pkgverify_level all`). Positions and kinds come from a generator seeded with 72, but written and
inserted bytes come from `os.urandom`, so the run can't be repeated byte for byte. The 3,364 disagreeing inputs were
kept for the re-check (`random-disagree.tar.gz` in the audit's own records; it isn't in the proof folder because the
files are binary).

| rpmcanon | rpmkeys on the input | rpmkeys on rpmcanon's output | Inputs |
|---|---|---|---|
| reject | reject | - | 16,184 |
| reject | accept | - | 3,364 |
| accept | accept | accept | 452 |
| accept | reject | any | 0 |
| accept | any | reject | 0 |

rpmcanon is stricter than librpm on the bytes no signature covers, and that is the only kind of disagreement seen.
The 3,364 inputs that only `rpmkeys` accepts fail these rpmcanon checks: reserved space (tag 1008) not zeroed
3,215; invalid package name in the lead 85; index entries out of order 22; OpenPGP signature packet that rpm-sequoia
accepts but rpmcanon's parser calls ill-formed 17; lead reserved bytes not zeroed 15; lead signature type 3; RPM
version in the lead 2; region trailer offset 2; package type in the lead 1; padding after the signature header 1;
trailing data 1 (`random-diff-categories.txt`). Each of these fails closed; at most a validly signed package that
isn't canonical would be refused.

Controls run before the campaign: the 8 trusted seeds are accepted and pass the oracle, the untrusted-key package is
rejected by both tools, and an accepted output with one payload byte flipped is flagged by the oracle.
