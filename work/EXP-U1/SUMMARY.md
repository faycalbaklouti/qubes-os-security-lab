# EXP-U1: dom0 update and template ingestion (Qubes OS 4.3.2)

Two findings, both need a compromised UpdateVM, neither is a signature bypass. No way was found to get
an unsigned or modified package into dom0. The audit is partial: the list of what was not checked is at
the end of `covered-clean.md` and is longer than the list of what was.

Nothing was posted anywhere. Neither finding has had an independent adversarial review yet.

## Findings

| # | Severity (proposed) | Component | Boundary | Default? | Evidence | PoC result |
|---|---|---|---|---|---|---|
| 01 | medium; hardening, variant of qubes-issues#8632 | `qubes-anaconda` `50-qubes.ks` + `qubes-release` 4.3-6 | UpdateVM to dom0 (package trust) | default on fresh R4.3.2 installs | live read-only checks on bare metal + real shipped binaries in a container | devel-key build accepted and installed by `dnf upgrade`; rejected when the keyring holds only the keys dom0's repos name |
| 02 | low; denial of service | `qubes-receive-updates` (qubes-core-dom0-linux 4.3.26) | UpdateVM to dom0 (disk space) | default | real shipped binaries in a container | 4 parallel calls held 300 of 320 MiB where one call is capped at 288; with the patch 3 of 4 calls are refused |

### 01: fresh installs trust the Devel and Community Templates keys for dom0 packages

The installer runs `rpm --import /etc/pki/rpm-gpg/*`. `qubes-release` 4.3-6 ships five key files there,
including the Devel Host Packages key added in July 2026. dom0's repository files use only three of the
five. dom0 accepts any package signed by a key in its keyring, so a compromised UpdateVM can have a
normal update install development builds from the `devel` repository. The attacker can't sign anything,
so this is a choice among existing devel builds, not arbitrary code. Only one small package was
installed in the test; a full devel upgrade was not run. The proposed patches are untested.
Details: `finding-01/report.md`.

### 02: parallel qubes.ReceiveUpdates calls get around the size limit

Each call gets its own limit of min(4 GiB, 90% of free space), and nothing stops the UpdateVM from
making several calls at once. It can fill dom0's root filesystem while it holds the connections open.
The patch adds a lock; it was tested in the container only. Details: `finding-02/report.md`.

## Checked and clean (details and line numbers in `covered-clean.md`)

- `createrepo_c` in dom0 runs only after every received RPM passed `rpmcanon` and `rpmkeys`. The lane
  brief's premise that it parses unverified RPMs does not hold for 4.3.26.
- 31,500 mutations of two signed packages through the dom0 acceptance pipeline: no modified main header
  or payload was accepted. Two accepted outputs differ in one byte of the signature packet that the
  signature does not cover; the installed content is identical.
- Replacing files after dnf5's confirmation prompt fails with a checksum error. This narrows the
  tracker's cross-software item 10.
- No Fedora 41 build currently outranks a Qubes-signed dom0 package of the same name.
- `qvm-template` verifies the signature before `rpm2archive` and `tar` touch the file (by reading).
- `qubes-dom0-update` does not evaluate anything the UpdateVM returns (by reading).

## Not done

No ASAN/UBSAN harnesses were built, although the lane asked for them. `librpm`, `rpm-sequoia`,
`libsolv`, `libdnf5`, `libarchive`, `tar`, `drpm`, `qvm-template-postprocess`, most of `qubes-vm-update`
and of the Salt module, and the UpdateVM-side scripts were not audited. No end-to-end run through a real
UpdateVM on a Qubes host was made.

## Files

- `findings.json`, `covered-clean.md`
- `finding-01/` and `finding-02/`: `report.md`, `poc/`, `patch/`
- `work/`: scripts and raw logs of experiments E1 to E5
- Sources and the container image are on the build host `aws2` under the same path (`src/`, `ctr/`).
- Left on the bare-metal host: `/root/e2e/expu1/` (one public RPM, the check script and its log).
