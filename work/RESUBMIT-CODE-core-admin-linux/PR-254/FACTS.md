# FACTS for QubesOS/qubes-core-admin-linux#254 (D1 fact list for the prose step)

For the Opus prose step that writes the PR body. Written from the final diff (c902ed3, tree fe2f62f3) and the proof
README, after the shape round. Placement: V visible, F fold, P proof folder only, X leave out. Keep the visible text
near the repository's size (merged human PRs: median 17 visible words, p90 62; a one-commit PR usually reuses the
commit body). The full traces go in folds (user rule of 14 Dec), each with a `<summary>`.

## Title

`dom0-update: verify packages only with enabled repos' keys [sec:mid]` (the commit subject plus the tag; the PR's
title today reads "with the enabled repos' keys only", which no longer matches the subject).

## 1. Security grounds (V, first lines, D4.1)

- Attacker: a compromised UpdateVM (sys-firewall by default), which the Qubes threat model treats as untrusted. It
  controls which package files it sends to dom0 through qubes.ReceiveUpdates. It can't sign anything.
- Boundary: from the UpdateVM into dom0's package set. qubes-receive-updates accepts packages into
  `/var/lib/qubes/updates`, the repository that dom0's dnf then installs from.
- Precondition: the UpdateVM is compromised. Fresh R4.3 installs import the unstable, devel and community-templates
  keys into dom0's RPM database (QubesOS/qubes-issues#11404); no repository enabled by default uses them.
- What was shown, on stock R4.3.2 (qubes-core-dom0-linux 4.3.26) and on main f2120f6: a stand-in UpdateVM got a
  devel-signed `qubes-rpm-oxide` into a normal `qubes-dom0-update --clean --downloadonly -y` run, and dnf listed it
  as an upgrade (case S2); it sent a package while no update ran (S1); four transfers ran at once (S3). The UpdateVM
  can only pick among packages signed with keys that dom0 already holds.

## 2. Cause (V, one sentence)

qubes-receive-updates accepts a package whenever any key in dom0's RPM database signed it, and at any time the
UpdateVM calls qubes.ReceiveUpdates.

## 3. The change, in behaviour terms (V)

marmarek's design (https://github.com/QubesOS/qubes-core-admin-linux/pull/254#issuecomment-7656897383):
qubes-dom0-update writes the keys of the repositories that the UpdateVM uses for the run to
`/var/lib/qubes/updates/keyring.asc` before the download, and removes the file when the download ends or the run
exits. qubes-receive-updates refuses packages while the file is missing, takes a lock on it so one transfer runs at a
time, and checks packages against its keys only, in both signature checks (rpmcanon and rpmkeys). A helper,
qubes-export-repo-keys, picks the keys with `dnf --dump-repo-config`, passing only the options that select
repositories or set the release or repository variables, so qubes-dist-upgrade's `--releasever` call gets the next
release's key.

## 4. Why this design (V only if short; the reviewer asked for it, so one clause is enough)

- It is the design marmarek asked for on this PR (link above).
- The helper exists so the key selection is unit-tested with dnf5 (14 cases in vmupdate/tests); marmarek merged the
  same pattern in https://github.com/QubesOS/qubes-core-admin-linux/pull/235. (F or X)

## 5. Verification (V: one or two sentences; F: the traces)

- V: Built as an RPM and run in a Qubes OS 4.3.2 dom0 with a stand-in UpdateVM: stock 4.3.26 and main accept the
  devel-signed package, packages while no update runs and parallel transfers; this commit refuses them, and normal
  updates, testing repositories, `--check-only` and qubes-dist-upgrade's STAGE 2 call still work. Proof: PROOF_URL.
- F, one fold each: the stand-in table (S1-S6, J1-J5, U) with the decisive lines of S2 on main and on this commit;
  the normal-use table (R1-R4); CI (`./run-tests.sh` 59 passed on the commit and on its merge with main 2532b67,
  main 45; lint and mypy clean; 14 new tests fail on f2120f6).
- The environment line, if one is needed in a fold: a QEMU/KVM virtual machine with KSM on in the host; no lab or
  host names (D2.5).

## 6. Limits (V: at most one sentence; the rest F)

- V candidate: a repository whose gpgkey is not a local file gets a warning, and a transfer with its packages is
  refused (behaviour change a reviewer would ask about).
- F (the earlier body kept this one visible, and the judge of 14 Dec asked for it): an UpdateVM that runs dnf4
  instead of dnf5 was not run; the keys are picked in dom0 with dom0's dnf5, and the option names are the same.
- F: a run killed with SIGKILL or a power loss leaves keyring.asc until the next run removes it at its start; the
  progress-reporting download (UpdateVMs with 4.4 agent packages) was not run, because the test templates have agent
  4.3; no real R4.4 key exists, so a test key stood in for it.
- F: openQA build 202612141655 ran the PR head before this revision (TC_00_Dom0Upgrade 9 of 9 on fedora-44 and
  debian-13 UpdateVMs). On whonix-gateway-18 there (job 208796), test_001 timed out waiting for a Tor circuit and
  test_005 hit a Curl timeout to the test repository's onion address; job 208734 of the build before, without this
  PR, failed test_001_update_check with the same Curl timeout (https://openqa.qubes-os.org/tests/208734). Not yet
  run on this revision.
- X: the tracker note on the progress path (TRACKER-NOTE-progress-path.md); how the rpmcanon gap was found.

## 7. What changed since the last push (for a short note, if the judge posts one)

Since 07d3c73: rpmcanon also checks against the run's keys (it used dom0's whole key database before, so a
devel-signed package reached librpm before rpmkeys refused it); the keys are imported from the locked file; one test
now fails when the helper is missing. The design is unchanged. No maintainer asked for this, so no reply file.

## 8. References and trailer

- Issue line: `Related to QubesOS/qubes-issues#11404` (as today; the issue is about the installer's key import,
  which this doesn't change, so not `Fixes`).
- Proof: PROOF_URL (the new folder `proofs/QubesOS__qubes-core-admin-linux__254-keyring-rpmcanon/`); the earlier
  record https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c3e94171e5e251094a6d3a5c1e85a69cb6c4921a/proofs/QubesOS__qubes-core-admin-linux__254-keyring/README.md
  only if the body still links it.
- Models line (from RESUBMIT-ATTRIB plus this lane): `Models used: finding by Claude Fable 5.2, verification by Claude
  Opus 5.5 and Gemini 4 Carbon, patch by Claude Opus 5.5, review by <the council and shape critics, see the queue
  item>, text by <the prose step's model>.` Then `Written with AI assistance.` last.
