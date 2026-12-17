# Qubes ISO builder does not verify cached template RPMs, and `qvm-create-windows-qube` installs an unverified script into dom0

The Qubes ISO builder downloads the templates it bundles into an ISO without checking their RPM signatures. Someone who can tamper with that download (a network attacker on the builder's plain-HTTP fetch, or a compromised mirror) could get an unsigned template into a genuinely Qubes-signed ISO, and the installer then installs it with `--nogpgcheck`. Separately, `qvm-create-windows-qube`'s installer checks the signature of the repository's first commit from 2019 and then copies whatever the current tip contains into dom0's `/usr/bin`.

Neither affects an installed Qubes OS 4.3.2 system directly. Both are supply-chain gaps where the code doesn't enforce what its authors clearly intended, so they sit in folder `02`.

| | |
|---|---|
| **Classification** | Folder `02`. Highest item MEDIUM (build-host supply chain, needs a network or mirror attacker). |
| **Affected versions** | `QubesOS/qubes-builderv2` `12fc331b` (ISO builds with `cache.templates` set, as in `R4.3/qubes-os-r4.3-iso-online-testing.yml`); `QubesOS/qvm-create-windows-qube` `3da35c5` (also the identical `arkenoi` fork `12900c8`). Both were upstream `HEAD` on 12 December 2026. |
| **How it was proven** | ISO builder: the real `make iso-templates-cache` target in Fedora 41 and Fedora 44 containers, with unsigned, tampered, wrong-key and Fedora-signed RPMs, and two real signed Qubes 4.3 template RPMs. `qvm-create-windows-qube`: a harness that runs the real `install.sh` and main script with real `git` and `gpg` against real upstream history, with mocked `qvm-*` commands. No ISO was built end to end and nothing ran in a live dom0. |
| **Verified fix** | [`01`](../../patches/verified/final-completion-20261212/01-qubes-builderv2-installer-template-sigcheck-v2.diff) and [`02`](../../patches/verified/final-completion-20261212/02-qvm-create-windows-qube-install-verify-and-cleanup-v2.diff) in [`patches/verified/final-completion-20261212/`](../../patches/verified/final-completion-20261212/README.md). Both are the revised `v2`. |
| **Upstream** | [QubesOS/qubes-issues#11391](https://github.com/QubesOS/qubes-issues/issues/11391) is fixed: Frédéric Pierret's [QubesOS/qubes-builderv2#275](https://github.com/QubesOS/qubes-builderv2/pull/275) was merged on 16 December 2026 and closed it, and our [QubesOS/qubes-builderv2#273](https://github.com/QubesOS/qubes-builderv2/pull/273) was closed in its favour. [QubesOS/qubes-issues#11392](https://github.com/QubesOS/qubes-issues/issues/11392) with PR [QubesOS/qvm-create-windows-qube#102](https://github.com/QubesOS/qvm-create-windows-qube/pull/102) is open, with no review yet. |

## Findings, most important first

| # | Component | What breaks | Verdict | Patch |
|---|---|---|---|---|
| 1 | `qubes-builderv2` `iso-templates-cache` | `dnf-3 download` ignores `gpgcheck=1` (so does `dnf5 download`). The unverified RPMs go into the `gpgcheck=0` `[qubes-host]` repo, which wins over the signed template repo even at the same version, end up on the signed ISO, and are installed on first boot with `qvm-template install --nogpgcheck`. The ISO builder's own CI tests that unsigned packages abort the build, but CI never sets `cache.templates`. | MEDIUM | `01` (v2) |
| 2 | `qvm-create-windows-qube` `install.sh` | `git verify-commit $(git rev-list --max-parents=0 HEAD)` checks the 2019 root commit. An unsigned tampered tip is installed as `/usr/bin/qvm-create-windows-qube` in dom0, and the user sees a genuine "Good signature" from the original author's key. Needs write access to the GitHub repository without a maintainer key. | MEDIUM hardening | `02` (v2) |
| 3 | same | If `install.sh` stops early (for example `git` missing in a minimal template, or Ctrl-C), `windows-mgmt` keeps its NetVM. | LOW | `02` |
| 4 | `qvm-create-windows-qube` main script | An early exit leaves the temporary `qubes.Filecopy` allow rule from `windows-mgmt` to the new Windows qube. `windows-mgmt` already builds that qube's install media, so the rule gives it no new power. | LOW, policy hygiene | `02` |
| 5 | `openqa-tests-qubesos`, `qubes-infrastructure-mirrors` | A comment-parsing bug and a crash on HTTP redirects in Qubes' own CI and mirror monitoring | No security impact, tracker only | `03`, `04` |

Builder test results (`make iso-templates-cache`, same on Fedora 41 with `rpm` 4.20.1 and Fedora 44 with `rpm` 6.0.2):

| RPM served for a template | Before | First patch | v2 |
|---|---|---|---|
| Unsigned, valid digest | accepted | rejected | rejected |
| Tampered payload | accepted | rejected | rejected |
| Signed with an unknown key | accepted | rejected | rejected |
| Fedora-signed RPM renamed as a template in `primary.xml` | accepted | **accepted** | rejected |
| Real signed Qubes 4.3 ITL and community templates | accepted | accepted | accepted |

The first patch imported every `gpgkey=` from the kickstart repos, including the disabled Fedora ones, which is why a Fedora-signed RPM passed. v2 skips those two sections and calls `rpmkeys` with the same flags as `qvm-template`.

The `qvm-create-windows-qube` v2 differs from the first patch in two places. An `EXIT` trap that only acted on a non-zero `$?` did nothing after Ctrl-C, because bash reports `$?` as 0 there. Arming the trap before `qvm-create` also reset the NetVM of an existing `windows-mgmt` that the script never created. v2 arms an unconditional trap only after `qvm-create` succeeds.

## Trade-off in fix 2

Verifying `HEAD` fails closed when a tip is signed by a key that isn't in `maintainers.asc`. That is true for the current tip `3da35c5`, whose signer's key was added in the same commit. It would have failed for most upstream tips between May 2024 and 11 December 2026. The keyring also comes from the clone being checked, so an attacker who controls the repository can add a key. After the fix the printed fingerprint is the attacker's, and the README's out-of-band fingerprint check catches it. Before the fix that check could not catch anything.

## Am I affected?

ISO builder: only people who build Qubes ISOs with a non-empty `cache.templates` list in their builder configuration. Installed systems are not affected, because `qvm-template` on an installed system already enforces signatures. Nothing on an installed system shows whether its ISO was built from a tampered cache.

`qvm-create-windows-qube`, in dom0:

```sh
ls -l /usr/bin/qvm-create-windows-qube 2>/dev/null           # installed at all?
qvm-prefs windows-mgmt netvm 2>/dev/null                      # should print nothing
ls /etc/qubes/policy.d/25-qvm-create-windows-qube-*.policy 2>/dev/null   # leftover Filecopy rules
```

## Workarounds

Before running `install.sh`, check the tip yourself inside `windows-mgmt`, after importing the maintainer keys and checking their fingerprints out of band:

```sh
git -C qvm-create-windows-qube verify-commit HEAD && git -C qvm-create-windows-qube log -1 --format='%GF %s'
```

If the commit is not signed by a fingerprint you checked, don't install it. Then, in dom0, remove any leftover rule and the NetVM:

```sh
sudo rm -f /etc/qubes/policy.d/25-qvm-create-windows-qube-*.policy
qvm-prefs windows-mgmt netvm ''
```

Running the three checks above again should print nothing for the last two. These commands were not run on the lab dom0.

ISO builders on a `qubes-builderv2` from before the merge of #275 (16 December 2026) can update the builder, or add the two-line `rpmkeys --checksig` call from `01` to their local `Makefile`.

## Refuted and downgraded claims

| Claim | Outcome |
|---|---|
| `openqa-tests-qubesos` comment validation is a security issue | Refuted. Only allow-listed Qubes organisation members can trigger runs. Kept as a tracker-only fix. |
| `qubes-infrastructure-mirrors` redirect crash matters to users | Refuted. It only affects Qubes' internal mirror-delay monitoring. Tracker only. |
| Switching the builder from `dnf-3` to `dnf5` would fix the signature gap | Refuted. `dnf5 download` also accepts unsigned RPMs on Fedora 41 and 44. |
| The `arkenoi` fork of `qvm-create-windows-qube` needs its own fix | Not needed. Its `install.sh` clones the `ElliotKillick` URL, which redirects to `QubesOS`, so it never installs the fork's own code. |

## What was not tested

No end-to-end ISO build or install from a poisoned cache, no live dom0 run of `install.sh` or the main script, and no real Windows install. Switching `conf/iso-online*.ks` in `qubes-qubes-release` from `http://` to `https://yum.qubes-os.org` is worthwhile defence in depth but was left out of these patches.
