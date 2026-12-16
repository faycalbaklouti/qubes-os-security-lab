# QubesOS/qubes-builder-gentoo#15: the stage3 is checked against its detached signature

An attacker on the download path could make the Gentoo template build extract a stage3 of their own as root. The build checked the signature of the stage3 hash file, `.DIGESTS`, but it also trusted hash lines appended after the signature. The fix checks the tarball against the detached signature that Gentoo publishes next to it. These runs, from 16 Dec 2026, show the bypass on `main`, the fix refusing five forged variants, and the bypass coming back when the fix is reverted. They also show that Gentoo's real stage3 still verifies with the fix, from distfiles.gentoo.org and from a mirror.

None of the R4.3 template repositories lists a Gentoo template, so only people who build one themselves are affected ([template-repos-check.sh](scripts/template-repos-check.sh), [log](logs/template-repos-check.log)).

## What ran

- Three trees of qubes-builder-gentoo. The first is `main` at `c668a71`. The second is the fix, tree `b6937a1`, which the logs name by an unsigned commit, `b13bab7`. The third reverts the fix on top of it, so its build script is the same as on `main`.
- qubes-builderv2 at `12fc331`, with its podman executor. The image comes from `dockerfiles/fedora.Dockerfile` of qubes-builderv2: Fedora 42 with GnuPG 2.4.9 and wget2 2.2.1 ([image-versions.log](logs/image-versions.log)). The Arch Linux devtools step is left out, because gitlab.archlinux.org refused the clone with HTTP 403, and Gentoo builds don't use it ([executor-image.diff](scripts/executor-image.diff)).
- Two test-only layers on that image. [test-layer-sudo.Dockerfile](scripts/test-layer-sudo.Dockerfile) turns off the PAM account check of sudo: without it, sudo failed in privileged containers on this host before any build step. [test-layer-gnupg-home.Dockerfile](scripts/test-layer-gnupg-home.Dockerfile) creates the GnuPG home of root before the build (see the last section).
- [final-runs.sh](scripts/final-runs.sh) runs everything below. Linux host with podman 4.9.3 and KSM on. Nothing here depends on timing or memory. Paths in the logs are shortened to `/home/user/gentoo-test`.

## The attack

[attack-run.sh](scripts/attack-run.sh) starts the executor image with `--add-host distfiles.gentoo.org:127.0.0.1` and a web server on port 80 that plays the attacker. The build downloads from `http://distfiles.gentoo.org` by default. The script runs the first two stage scripts as root, in the environment that `prepare-image` of qubes-builderv2 sets up: `env -i` with the variables of the template Makefile. The server sends what [make-forged-roots.sh](scripts/make-forged-roots.sh) prepares:

- Gentoo's real, signed `latest-stage3-amd64-systemd.txt`, which has no SHA512 section of its own ([copy](logs/latest-stage3-amd64-systemd.txt));
- a dummy stage3 that holds one file, `MODIFIED`;
- as `.DIGESTS`, that signed list with `# SHA512 HASH` and the dummy's hash appended.

The build doesn't verify the stage3 list, so the attacker also chooses the file name. In runs B6 and B7 the list names the stage3 `-h` or `--help` ([make-dash-roots.sh](scripts/make-dash-roots.sh)). The fix passes full paths to gpg, so it can't read such a name as an option.

| Run | Tree | Served as `<stage3>.asc` | Result | `MODIFIED` extracted |
|---|---|---|---|---|
| [B1](logs/attack-B1-main-forged-digests.log) | `main` | not fetched (`main` uses `.DIGESTS`) | `Good signature`, then `stage3-...tar.xz: OK` | yes |
| [B2](logs/attack-B2-fix-no-asc.log) | fix | nothing (HTTP 404) | wget exits 8 | no |
| [B3](logs/attack-B3-fix-forged-digests-as-asc.log) | fix | the forged `.DIGESTS` | `not a detached signature` | no |
| [B4](logs/attack-B4-fix-real-asc.log) | fix | Gentoo's real `.asc` for the real stage3 | `BAD signature` | no |
| [B5](logs/attack-B5-fix-reverted-forged-digests.log) | fix reverted | not fetched | `Good signature`, then `OK` | yes |
| [B6](logs/attack-B6-fix-name-dash-h.log) | fix | Gentoo's real `.asc`, stage3 named `-h` | `BAD signature` | no |
| [B7](logs/attack-B7-fix-name-dash-help.log) | fix | Gentoo's real `.asc`, stage3 named `--help` | `BAD signature` | no |

B1 on `main`:

```text
gpg: Good signature from "Gentoo Linux Release Engineering (Automated Weekly Release Key) <releng@gentoo.org>" [expired]
stage3-amd64-systemd-20261213T170451Z.tar.xz: OK
  --> Extracting Gentoo gentoo stage3...
### install dir: MODIFIED present
```

B4 with the fix:

```text
gpg: BAD signature from "Gentoo Linux Release Engineering (Automated Weekly Release Key) <releng@gentoo.org>" [expired]
    --> Wrong signature for stage3-amd64-systemd-20261213T170451Z.tar.xz
### install dir: MODIFIED absent
```

## Normal use

`./qb -t gentoo-minimal template prep` downloads the real files from distfiles.gentoo.org ([prep-runs.sh](scripts/prep-runs.sh), [main.yml](scripts/main.yml), [fix.yml](scripts/fix.yml)):

| Tree | Result |
|---|---|
| `main` ([log](logs/qb-main-gnupg-home.log)) | `Good signature` on `.DIGESTS`, `OK`, stage3 extracted, stops at "Downloading latest Portage" |
| fix ([log](logs/qb-fix-gnupg-home.log)) | `Good signature` on the `.asc`, stage3 extracted, stops at the same step |

The fix also verifies and extracts the stage3 from a mirror, `GENTOO_DISTFILES=https://gentoo.osuosl.org` ([live-runs.sh](scripts/live-runs.sh), [log](logs/mirror-fix-osuosl.log)). It then stops at the same step. A mirror must now serve the `.asc` instead of `.DIGESTS`. Gentoo's own server and three mirrors serve both next to the current stage3 ([mirror-asc-check.sh](scripts/mirror-asc-check.sh), [log](logs/mirror-asc-check.log)).

Every run stops at the Portage snapshot download, with and without the fix. The snapshot list on distfiles.gentoo.org now has a `title` attribute on each link. So the pattern on `main` picks a broken file name, and wget exits 8 ([portage-listing-check.log](logs/portage-listing-check.log)):

```text
PORTAGE_LATEST=[portage-20261215.tar.bz2" title="portage-20261215.tar.bz2]
wget exit code: 8
```

## New executor containers

In a new executor container root has no GnuPG home. The key import in the script creates it with `use-keyboxd`, and from then on gpg ignores the `--keyring` option of the script ([gpg-home-probe.log](logs/gpg-home-probe.log), [gpg-home-probe.sh](scripts/gpg-home-probe.sh): no key is visible to the next call). So the stage3 check fails for every stage3, on `main` and with the fix:

```text
gpg: Note: Specified keyrings are ignored due to option "use-keyboxd"
gpg: Can't check signature: No public key
    --> Wrong signature for stage3-amd64-systemd-20261213T170451Z.tar.xz
```

The qb runs ([main](logs/qb-main-new-container.log), [fix](logs/qb-fix-new-container.log)) and the attack runs [A1](logs/attack-A1-main-new-container.log) and [A2](logs/attack-A2-fix-new-container.log) stop there, before anything is extracted. That's why the runs above create the GnuPG home of root first, as on a system where root has used gpg before. Ubuntu's gpg doesn't turn keyboxd on, so there the check works without it. GnuPG 2.4.4 on Ubuntu 24.04 sees all four keys in each case of the probe ([ubuntu-probe.sh](scripts/ubuntu-probe.sh), [log](logs/gpg-home-probe-ubuntu.log)).

## Not covered

- The Qubes executor (a disposable).
- A full template build: on `main` every build stops at the Portage snapshot download.
- An older stage3 that Gentoo signed, served with its own `.asc`: the fix accepts it, like any detached-signature check. `02_install_groups.sh` then updates all packages (`emerge --update --deep @world`).

Written with AI assistance: an AI agent ran these tests and wrote this page, and no step was checked by hand.

<!-- models: QubesOS/qubes-builder-gentoo#15 -->
## Models used for each step of QubesOS/qubes-builder-gentoo#15

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB/attribution.json, updated by DEEP-ATTRIB: found in the 9-12 Dec audit passes; no record ties the finding to a session) |
| verification | Claude Opus 5.5 (lane L8-e2e-build-boot, proof folder proofs/QubesOS__qubes-builder-gentoo__15, 12 Dec, per attribution.json); Claude Opus 5.5 (lane RESUBMIT-V3-builder-gentoo, 16 Dec: every run on the final tree in qubes-builderv2's Fedora executor image, proof folder QubesOS__qubes-builder-gentoo__15-detached-signature) |
| code | Claude Opus 5.5 (lane RESUBMIT-V3-builder-gentoo: commit b13bab7, tree b6937a1, and its commit message; every assistant message of the lane transcript /srv/lanes/RESUBMIT-V3-builder-gentoo/out.jsonl is anthropic/claude-opus-5-5, no fallback). No line of the earlier patch by Gemini 4 Neon and Gemini 4 Carbon (attribution.json) is kept. |
| review | unknown (no pre-posting review of the original PR, attribution.json), GPT 6.3 Astra (this lane's council: plan round 1, patch round 2, shape round 2 = ship on tree b6937a1), Gemini 4 Neon (shape round 1: shrink on the earlier tree 3d495b3, the dash-name bypass; GPT 6.3 Astra's answer in that round was empty and is not counted), GPT 6.3 Astra (prose round 1 on body and title, reply round 1: cuts and reader) |
| text | Claude Fable 5.1 (body: third prose_writer.py draft in a clean context; reply), cut by GPT 6.3 Astra; Claude Opus 5.5 (fact sheets, two restorations and one deletion after the cut round, the disclosure sentences, proof page). Replaces the earlier body by Gemini 4 Neon (11 Dec), Gemini 4 Carbon (12 Dec) and Claude Opus 5.5 (security-grounds paragraph, 14 Dec). |
| kind judgement | GPT 6.3 Astra with Gemini 4 Neon as refusal fallback (SEC-KIND-SWEEP-20261214 proposed sec:mid; its transcript has 72 GPT 6.3 Astra and 129 Gemini 4 Neon messages); Claude Opus 5.5 (SEC-KIND-XFAM confirmed sec:low, 14 Dec); Claude Opus 5.5 (this lane, 16 Dec: kept sec:low after the narrower precondition found on re-proof) |
<!-- /models: QubesOS/qubes-builder-gentoo#15 -->
