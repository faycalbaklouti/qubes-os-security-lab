# rpmcanon fuzzing: design, controls and results

A coverage-guided fuzzing campaign of about 24 core-hours found no crash in the first package check of dom0 updates.
Every package that check accepted passed the full rpm signature check after the rewrite and kept the main header and
payload of a real signed package. Where
rpmcanon and rpm disagreed, rpmcanon was always the stricter one.

`rpmcanon` is the first program dom0 runs on every file that the UpdateVM sends for a dom0 update, and `qvm-template`
runs it on every template download. The campaign tested qubes-rpm-oxide 0.2.9 at commit 7d453a28, the same commit on
`main` and `release4.3`.

## Environment

The fuzz targets ran in a Fedora 41 container with the rpm libraries of a stock dom0: rpm and rpm-libs
4.20.1-1.fc41, and rpm-sequoia 1.7.0-5.fc41. cargo-fuzz 0.13.2 built them with rustc 1.102.0-nightly from 16 December
2026. libFuzzer ran with AddressSanitizer on the Rust code, with debug assertions and overflow checks on. librpm and
rpm-sequoia are the system libraries, without instrumentation. The key database holds the Fedora 41 primary key
`e99d6ad1` and the Qubes OS Release 4.3 key `7f3fada4`.

## Targets

All three targets call the library function that the `rpmcanon` binary calls. They use the options of the dom0
update path: old packages allowed, weak hashes refused.

| Target | Input | What it reaches |
|---|---|---|
| `canon_full` | a whole package file | lead, signature header, OpenPGP packets, main header framing, payload hashing |
| `canon_splice` | a selector byte, then everything before the main header | the bytes an UpdateVM controls without a key, in front of a real signed main header and payload, so that mutated inputs still verify and the accept path runs often |
| `sigpkt` | one OpenPGP signature packet | the OpenPGP parsers of rpmcanon and of librpm, which rpmcanon asserts agree |

The seeds are 8 real signed packages under 10 KB. Four come from Fedora 41 updates (adwaita-fonts-all,
ektype-baloo-2-fonts-all, gpgverify, twr-mint-mono-fonts-all). The other four come from Qubes R4.3 current (anaconda,
dummy-backlight-dom0, qubes-mgmt-salt-dom0-formulas, qubes-mgmt-salt-shared-formulas). A ninth seed is a Fedora 33
package from the rpm-oxide test data, signed by a key the database doesn't hold. The `sigpkt` target started from 14
packets: the 12 signature packets of those packages and the 2 test signatures of rpm-oxide. A small dictionary holds
RPM magic values and signature tag numbers.

## Oracle and controls

`oracle.py` checks every distinct output that rpmcanon accepted:

1. `rpmkeys -K` with `_pkgverify_level all` and the same key database accepts the rewritten package.
2. The `rpmcanon` binary, built from the same source, accepts the same input and writes the same bytes.
3. The header digest that librpm finds in the output equals the SHA-256 of the main header that rpmcanon verified.
4. The output holds the same package as the input: name, epoch, version, release and architecture.

The payload digest is covered by checks 1 and 3 together. With every check required, `rpmkeys` fails a package whose
payload doesn't match the digest in its main header. Check 3 ties that header to the one rpmcanon verified.

A second check runs rpmcanon and `rpmkeys -K` on every input left in the evolved corpora and counts where they
disagree. `variants.py` compares each accepted output with the output for its unmodified seed and names the bytes
that differ.

Before the campaign, rpmcanon accepted the 8 trusted seeds and they passed the oracle. Both tools rejected the package
with the unknown key. The oracle also flagged an accepted output with one changed payload byte (`negctl.txt`).

## Results

The campaign ran twice on 17 December. The first run started at 02:46 UTC and stopped at 03:51, after about 3,870
seconds, when another job on the host removed its container. The second run resumed from the saved corpora at 03:55 and ran
for 7,000 seconds. Each run had 8 worker processes: 4 forks of `canon_splice` and 2 each of the other targets.

| Target | Executions, run 1 | Executions, run 2 | Total | Coverage at the end of run 2 (edges, features) | Final corpus |
|---|---|---|---|---|---|
| `canon_splice` | 529,578,032 | 1,063,585,351 | 1,593,163,383 | 1,283, 2,104 | 289 |
| `canon_full` | 186,311,823 | 282,181,465 | 468,493,288 | 1,196, 2,062 | 290 |
| `sigpkt` | 1,215,062,686 | 2,510,022,491 | 3,725,085,177 | 372, 634 | 229 |
| all | 1,930,952,541 | 3,855,789,307 | 5,786,741,848 | | |

Neither run produced a crash, a timeout or an out-of-memory case, and the crash directories stayed empty
(`final-stats.txt`). libFuzzer counts coverage per run: run 1 ended at 1,319, 1,241 and 372 edges.

All 907 distinct packages that rpmcanon accepted passed checks 1 to 3 (`oracle-final.txt`, `oracle-report.json`).
`variants.py` matched each output to its seed, and the main header and payload are byte-identical to the seed in all
907 (`variants-final.txt`). 8 outputs equal the canonical output of their seed. The other 899 differ only at bytes
50 and 51 of the header signature packet. In all 8 seeds that packet is a V4 RSA/SHA-256 signature, and those two
bytes are the hash prefix, which the signature doesn't cover.

For 19 of the 907, rpm refuses the input but accepts the output. 13 inputs lack the header digests of the unsigned
signature header, and `rpm -qp` refuses 6 because of a value in tag 5091. rpmcanon writes that part anew, so this is
the expected direction.

The second check ran both tools on the 579 inputs left in the `canon_full` and `canon_splice` corpora. They
disagreed on 5, each time with rpmcanon rejecting and rpm accepting. rpmcanon refused unzeroed padding 3 times and a
second entry with tag 268 once. The fifth package had only the legacy signature over header and payload left.

## The same binary as in dom0

The signed qubes-rpm-oxide-0.2.9-1.fc41 package passes `rpmkeys -K` with the Qubes 4.3 key, header and payload
digests included (`shipped.log`). Its `rpmcanon` binary has the SHA-256
`98d77f7724322eb005d2f4cae7d9f42da806931aabe794b36211dd4a63664c09`. A stock R4.3.2 dom0 on bare metal runs the same
file, with `rpm -V` clean. It gave the same verdict and the same output bytes as the build of the campaign on all
1,486 inputs tried, the 579 corpus inputs and the 907 accepted ones (`shipped-vs-build.json`).

## Random differential

`random_diff.py` made 20,000 inputs from the 8 trusted seeds with random bit, byte, word, insert and delete
mutations. Half of them changed only the bytes before the main header. Each input went through the shipped rpmcanon
and through the full rpm signature check, `rpmkeys -K` with every check required.

| rpmcanon | rpmkeys on the input | rpmkeys on the rpmcanon output | Inputs |
|---|---|---|---|
| reject | reject | not run | 16,184 |
| reject | accept | not run | 3,364 |
| accept | accept | accept | 452 |
| accept | reject | any | 0 |
| accept | any | reject | 0 |

So rpmcanon is stricter than librpm on the bytes no signature covers, and that is the only kind of disagreement. Each
of the 3,364 inputs that only `rpmkeys` accepts fails one of these checks in rpmcanon (`random-diff-categories.txt`):

| Inputs | rpmcanon refuses |
|---|---|
| 3,215 | reserved space that isn't zeroed |
| 85 | an invalid package name in the lead |
| 22 | index entries out of order |
| 17 | an OpenPGP signature packet that rpm-sequoia accepts and the rpmcanon parser calls ill-formed |
| 15 | reserved bytes in the lead that aren't zeroed |
| 3 | the signature type in the lead |
| 2 | the RPM version in the lead |
| 2 | the region trailer offset |
| 1 | the package type in the lead |
| 1 | padding after the signature header |
| 1 | trailing data |

All of these fail closed: at worst rpmcanon refuses a validly signed package that isn't canonical. The positions and
kinds of the mutations come from a generator seeded with 72, but the written and inserted bytes come from
`os.urandom`. So the run can't be repeated byte for byte. The 3,364 disagreeing inputs are kept in the audit's own
records, not here, because they are binary files.

## Files

| File | What it holds |
|---|---|
| `harness/fuzz/` | the cargo-fuzz crate with the three targets |
| `harness/setup.sh`, `harness/run_campaign.sh`, `harness/restart.sh` | the build of the container and the targets, the campaign, and its resume after a stop |
| `harness/oracle.py`, `harness/variants.py`, `harness/shipped_vs_build.py`, `harness/random_diff.py` | the oracle and the differential checks |
| `harness/make_corpus.py`, `harness/controls.sh`, `harness/controls2.sh` | the seed corpus and the controls |
| `negctl.txt`, `shipped.log`, `random-diff.txt`, `random-diff.json`, `random-diff-categories.txt` | the control, the shipped package check and the random differential |
| `final-stats.txt` | the last status line of every target in both runs, the crash count and the corpus sizes |
| `oracle-final.txt`, `oracle-report.json` | the oracle summary and its result for every accepted package |
| `variants-final.txt`, `variants-report.json` | the comparison of every accepted output with its seed |
| `shipped-vs-build-final.txt`, `shipped-vs-build.json` | the shipped binary against the build of the campaign |
| `prep-serve.log`, `tplconf-build.log` | how the test files for the lab were made, with the delta RPM check |

Written with AI assistance: Claude Opus 5.5 built the fuzz targets and the oracle, ran the campaign and wrote this page, and nothing was checked by hand.
