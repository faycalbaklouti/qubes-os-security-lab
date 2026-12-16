# Facts for QubesOS/qubes-issues#11386 (body rewrite)

Title (unchanged): Gentoo template build accepts unsigned hashes appended to a signed .DIGESTS file [sec:low]

- What breaks: the Gentoo template build checks the signature of the stage3 `.DIGESTS` file, then reads hash lines from the whole file, signed or not. An unsigned hash line appended to a Gentoo-signed file is accepted, as long as the signed part has no SHA512 hash of its own.
- Security grounds (kind sec, priority low; confirmed by the cross-family kind review): attacker = someone who controls a Gentoo mirror or the network path of the build (the default download URL is plain http://distfiles.gentoo.org). What they control: the stage3 tarball and its `.DIGESTS` file served to the build. Effect/boundary: the build extracts a stage3 of their choice as root and makes the template from it, without any signing key. Precondition: only people who build a Gentoo template themselves; neither R4.3 template repository lists a Gentoo template (https://yum.qubes-os.org/r4.3/templates-community/rpm/ and https://yum.qubes-os.org/r4.3/templates-community-testing/rpm/). What was shown: running the build script alone on Linux, it reported a good signature on Gentoo's signed stage3 list with an appended unsigned hash, accepted the hash and extracted a dummy tarball (run 16 Dec 2026).
- Release: R4.3, qubes-builder-gentoo at c668a71 (main).
- Steps (the script below was run exactly as written on 16 Dec 2026, Ubuntu 24.04, GnuPG 2.4.4; it serves a dummy stage3 and its `.DIGESTS` from a local web server, so no network attacker is needed):
  1. On a Linux machine with git, wget, xz, GnuPG and Python 3, save this as `repro.sh` in an empty directory:
```sh
git clone -q https://github.com/QubesOS/qubes-builder-gentoo && git -C qubes-builder-gentoo checkout -q c668a71
d=www/releases/amd64/autobuilds; mkdir -p $d
wget -q -P $d https://distfiles.gentoo.org/releases/amd64/autobuilds/latest-stage3-amd64-systemd.txt
s=$(sed -n 6p $d/latest-stage3-amd64-systemd.txt | cut -d' ' -f1)
mkdir -p $d/$(dirname $s) x chroot && touch x/MODIFIED && tar cJf $d/$s -C x .
{ cat $d/latest-stage3-amd64-systemd.txt; echo '# SHA512 HASH'; (cd $d/$(dirname $s) && sha512sum $(basename $s)); } > $d/$s.DIGESTS
python3 -m http.server -d www 8000 >/dev/null 2>&1 & sleep 1
GNUPGHOME=$(mktemp -d) GENTOO_DISTFILES=http://127.0.0.1:8000 CACHE_DIR=$PWD/cache \
  TEMPLATE_CONTENT_DIR=$PWD/qubes-builder-gentoo/scripts bash qubes-builder-gentoo/prepare-chroot-base $PWD/chroot gentoo; echo "exit code: $?"
ls chroot/MODIFIED; kill $!
```
  2. Run `bash repro.sh`.
- Expected: the build script stops before extracting the tarball, because the signed part of the `.DIGESTS` file has no hash for it.
- Actual, decisive lines (16 Dec run):
```text
gpg: Good signature from "Gentoo Linux Release Engineering (Automated Weekly Release Key) <releng@gentoo.org>" [expired]
stage3-amd64-systemd-20261213T170451Z.tar.xz: OK
  --> Extracting Gentoo gentoo stage3...
chroot/MODIFIED
```
  Note for the reader: the run then exits 1 at a `touch` after the extraction, because the dummy tarball has no `etc` directory. `repro.sh` uses Gentoo's signed list of the latest stage3, which has no SHA512 hash.
- Cause pointer (one permalink): https://github.com/QubesOS/qubes-builder-gentoo/blob/c668a7141f33dcf48314ce69541f9b95260cad68/prepare-chroot-base#L51-L58
- Fix: QubesOS/qubes-builder-gentoo#15 (open). It carries the explanation. With its current head (5c2610a), the same script stops with `--> Wrong checksum for stage3-amd64-systemd-20261213T170451Z.tar.xz` and extracts nothing. DemiMarie asked on the PR whether Sequoia should be used; that is about the fix and is answered there, not in this issue.
- Proof page for this run (script, both logs, model for each step): PROOF_URL (write this placeholder exactly; the publisher replaces it).
- Dropped on purpose: the earlier container-harness folds, how the bug was found.
- Disclosure sentence facts: an AI agent ran the steps and wrote this text; nothing was checked by hand by a person.

Format: QubesOS/qubes-issues, an edit in place of our own open issue. Use the six template headings exactly, nothing else: ### Qubes OS release, ### Brief summary, ### Steps to reproduce, ### Expected behavior, ### Actual behavior, ### Additional information. Expected and Actual are observations, one line each plus the decisive output lines. Additional information points (cause, fix link, proof, workaround, limitation), it doesn't narrate. At most one <details> fold with the decisive lines of the observed trace; full logs stay on the proof page. No mentions (the issue is already open). No lab host or lab qube names, no lane or audit IDs, no model names except in the last line. The body ends with exactly one line of the form `Written with AI assistance: <what the AI did and what was checked by hand>.` and has no other model line; the proof page lists the model for each step.
