# unman/shaker `qubes-doc` and `qubes-builder`: expired GitHub CLI key, end-to-end test

The qubes-doc and qubes-builder formulas can no longer install the GitHub CLI. On `main`, dnf rejects the package
with `Transaction failed: Signature verification failed`. The bundled key expired on 2026-09-05, and GitHub signs
current packages with a newer key. With [unman/shaker#37](https://github.com/unman/shaker/pull/37), both install
states get gh 2.107.0 and import the new key.

Table A has the live runs on Qubes OS 4.3.2. Table B repeats the two key steps of the formula in containers, on the
Fedora releases of the formulas' own templates and on Fedora 44.

## The files

| | `main` 963a992 | The PR, commit 8958e893 |
|---|---|---|
| `gh.asc` in both formulas, SHA-256 | `ccae5365...`: only key `23F3D4EA75716059`, created 2022-09-06, expired 2026-09-05 | `cec6e9ed...`: the same key and `5612B36462313325`, created 2026-04-07, no expiry |
| `gpgkey` in both `gh-cli.repo` files | the keyserver.ubuntu.com lookup of `0x23F3D4EA75716059` | GitHub's keyring file, the first URL below |

Both files of the PR are byte for byte the files GitHub publishes:

- `gh.asc` is https://cli.github.com/packages/githubcli-archive-keyring.asc, SHA-256
  `cec6e9ed82d3949ca5f4428cc968b41ef5e7416cb3653cdfc2a421977663bbfd`.
- `gh-cli.repo` is https://cli.github.com/packages/rpm/gh-cli.repo, SHA-256
  `29481151c94b18968d47dc5987c7ccc9c663a94fb819cc1cc9385b5d2f5d3a93`.

I checked both hashes again on 16 Dec 2026. The key listing of both files is in `containers/checks-20261216.txt`.

## A. Live on Qubes OS 4.3.2, 12 Dec 2026

| | |
|---|---|
| System | Qubes OS 4.3.2 on bare metal, Xen 4.19.6, `qubes-core-dom0-4.3.53-1.fc41`, `qubes-mgmt-salt-dom0-4.2.4-1.fc41` |
| Qubes | throwaway qubes based on `fedora-44-xfce`: Fedora 44, dnf5 5.4.9, rpm 6.0.2 |
| Network | The host's qubes have no net qube. A proxy in dom0 stood in for the update proxy (`logs/dom0-gh-proxy.py`, `logs/setup.log`). |
| How | For each tree, the directory of the formula went to `/srv/salt/` in dom0, and `qubesctl --skip-dom0 --show-output --targets=<qube> state.apply <formula>.install` applied it. Before each run the script removed gh, the GitHub keys and both files from the qube. |

| Run | `main` | The PR |
|---|---|---|
| A1, `qubes-doc.install` | fails at gh: `Signature verification failed` | gh 2.107.0, key `7F38BBB5...62313325` imported |
| A2, `qubes-builder.install` | the same failure | gh 2.107.0, the same key imported |
| A3, the two key steps by hand | `Import of the key didn't help, wrong key?` | `Complete!`, gh 2.107.0 |

A3 runs `rpm --import /etc/pki/rpm-gpg/gh.asc` and then `dnf install gh`, as the install state does. A1 and A2 ran
in one qube between 10:05 and 10:10 UTC. A3 and a second pair of qubes-doc runs ran in another qube. Another test
restarted qubesd during the first PR attempt of that pair. That attempt is kept in `logs/state-patched-attempt1-qubesd-down.log`, and the run was repeated.

On Fedora 44 each state still reports one failed package with the PR. For qubes-doc it is `nodejs`, and the
`nodejs22` packages were installed. For qubes-builder it is `pacman-key`. Both are package-name problems and have
nothing to do with the key.

## B. Containers, 15 Dec 2026

The qubes-doc formula builds its template from `fedora-42`, and the qubes-builder formula from `fedora-43-minimal`.
These runs repeat the two key steps in Fedora 42, 43 and 44 images from `registry.fedoraproject.org`, with podman.
The script `containers/gh-inner.sh` puts the two files in place, imports the key and installs gh. Two wrapper scripts
run it for each file set in `containers/gh-variants/`:

- `main` and `pr` hold the files of each tree.
- `asc-only` holds the new key file with the old repo file.
- `reverted` comes from reverting the commit, so it holds the old files again.
- `main-noimport` and `pr-noimport` skip the import, so dnf finds the key only through the repo file.

The wrapper scripts show the scratch folder of the test host as `/work`.

| File set | Fedora 42, rpm 4.20.1 | Fedora 43, rpm 6.0.2 | Fedora 44, rpm 6.0.2 |
|---|---|---|---|
| `main` | fails | fails | fails |
| `pr` | gh 2.107.0 | gh 2.107.0 | gh 2.107.0 |
| `asc-only` | gh 2.107.0 | gh 2.107.0 | gh 2.107.0 |
| `reverted` | fails | fails | fails |
| `main-noimport` | fails | fails | fails |
| `pr-noimport` | gh 2.107.0 | gh 2.107.0 | gh 2.107.0 |

Every failure ends in `Signature verification failed`. Fedora 42 reports `Public key is not installed` after the
import. The other failures fetch the expired key from the keyserver and report `Import of the key didn't help,
wrong key?`. In the `pr-noimport` runs dnf imports the new key from GitHub's file.

So the new key file alone fixes the install state, which imports it first. The `gpgkey` line decides the result when
the key isn't in the rpm database yet. With GitHub's file, `rpm --import` still warns that the old certificate has
expired, and it exits 0. All 18 runs are in `containers/container-matrix-20261215.log`.

## What was not covered

- A live run on the formulas' own templates. An attempt on 15 Dec on another test system ended without a result,
  because its qrexec calls were refused or timed out. Table B stands in for it.
- The create and clone states of both formulas, and installing the formulas as packages.
- The caching-proxy branch of both install states. It rewrites only `baseurl` and `metalink` lines.

## Files

| Path | What it holds |
|---|---|
| `logs/state-qubes-doc-*.log`, `logs/state-qubes-builder-*.log` | A1 and A2: `stock` is `main`, `patched` is the PR |
| `logs/dnf-*.log`, `logs/state-*.log`, `logs/state-*-full.out` | A3 and the second pair of `qubes-doc.install` runs |
| `logs/*.sh`, `logs/dom0-gh-proxy.py`, `logs/setup.log` | the scripts of table A and the proxy setup |
| `containers/` | table B: the scripts, the file sets, the 18 runs and the checks of 16 Dec |

Models used: finding, patch (commit `8958e893`, 12 Dec) and the table A runs by models that weren't recorded. Claude Opus 5.5 derived the same tree again from `main` on 15 Dec and kept the posted commit. Review on 12 Dec by Claude Fable 5.2 and Gemini 4 Carbon. Table B runs and the checks of 16 Dec by Claude Opus 5.5, with the table B results checked by GPT 6.3 Astra. Review of the plan by GPT 6.3 Astra and Gemini 4 Neon on 15 Dec, and by GPT 6.3 Astra on 16 Dec. Review of the final tree on 16 Dec by GPT 6.3 Astra. Text of the PR description by Claude Opus 5.5, with three rounds of cut and reader review by GPT 6.3 Astra. Text of this page by Claude Opus 5.5.

Written with AI assistance.

<!-- models: unman/shaker#37 -->
## Models used for each step of unman/shaker#37

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | not recorded (RESUBMIT-ATTRIB/attribution.json, entry unman/shaker#37) |
| code | commit 8958e893 by an unrecorded model (12 Dec); re-derived from main with the identical tree by Claude Opus 5.5 on 15 Dec and kept unchanged by Claude Opus 5.5 on 16 Dec |
| verification | table A live runs of 12 Dec by models that were not recorded; table B container runs of 15 Dec by Claude Opus 5.5, results checked by GPT 6.3 Astra; hash and key checks of 16 Dec by Claude Opus 5.5; reviews by Claude Fable 5.2 and Gemini 4 Carbon (12 Dec, advisory 56) |
| text | PR body by Claude Opus 5.5 through prose_writer.py (two writer runs, both claude-opus-5-5; the final text is from the second, item RESUBMIT-V3-unman-shaker-PR-37-r3, taken from its writer session's final message because the tool's wrapper timed out after the session had finished), cut and reader review by GPT 6.3 Astra in three rounds; fact sheet, disclosure sentence, proof README and the two corrections after the last cut by Claude Opus 5.5 |
| review | shape round 16 Dec on tree a01e116d: GPT 6.3 Astra (ship, 0 blocking), plan round 16 Dec: GPT 6.3 Astra (keep the commit; 3 blocking points on the text, all answered in FACTS.md and the new body), prose rounds 1 to 3: GPT 6.3 Astra (cut and reader, all clean), 15 Dec plan round: GPT 6.3 Astra and Gemini 4 Neon (Gemini 4 Carbon timed out), 12 Dec: Claude Fable 5.2 and Gemini 4 Carbon (advisory 56) |
<!-- /models: unman/shaker#37 -->
