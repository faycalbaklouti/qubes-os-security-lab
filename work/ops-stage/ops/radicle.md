# Radicle mirrors

The audit repository, the performance review and the backups are mirrored on the Radicle peer-to-peer network,
so they stay available without GitHub and without the workstation.

| Repository | RID |
|---|---|
| This audit repository (`qubes-os-security-lab`), mirror of GitHub `main` | `rad:z33Sbao1ngDKwEMumeHqbMKVU7EeW` |
| Backups (`qubes-audit-backups`): newest encrypted transcripts archive, split in parts, plus `SHA256SUMS`; and `tracker-lfs/`, every Git LFS object of this repository (public, not encrypted) | `rad:z3qgVcFhcYubVpM9MhgYBan8LqREe` |
| Performance review (`qubes-os-performance-review`), mirror of GitHub `main` of `faycalbaklouti/qubes-os-performance-review` | `rad:z2Cyy9U6DyAZXiftzJ2iU27uij2MA` |

Publishing node: `did:key:z6MkfFLodFnnnrgbj75nDCtqDsbqQhw5N46RS5vf5n9TQXYk` (alias `faycalbaklouti-qubes-audit`).

Clone:

    rad clone rad:z33Sbao1ngDKwEMumeHqbMKVU7EeW
    GIT_LFS_SKIP_SMUDGE=1 git clone https://iris.radicle.network/z33Sbao1ngDKwEMumeHqbMKVU7EeW.git   # plain git, no Radicle tools
    git clone https://iris.radicle.network/z3qgVcFhcYubVpM9MhgYBan8LqREe.git                         # backups; cat part-* > x.gpg
    git clone https://iris.radicle.network/z2Cyy9U6DyAZXiftzJ2iU27uij2MA.git                         # performance review

This repository stores binaries with Git LFS, and Radicle has no LFS, so the mirror only has pointer files for
them. `tracker-lfs/README.md` in the backups repository shows how to put the real files back
(`tar -x` into `.git/lfs/objects`, then `git lfs checkout`).

Web views, on any of iris.radicle.network, seed.cielago.xyz, seed.heptapod.dev, radicle.jarg.io,
radicle.jobby.work and seed.pipapo.org:

    https://radicle.network/nodes/iris.radicle.network/rad:z33Sbao1ngDKwEMumeHqbMKVU7EeW
    https://radicle.network/nodes/iris.radicle.network/rad:z3qgVcFhcYubVpM9MhgYBan8LqREe
    https://radicle.network/nodes/iris.radicle.network/rad:z2Cyy9U6DyAZXiftzJ2iU27uij2MA

and on seed.radicle.at as `https://app.radicle.at/nodes/seed.radicle.at/<RID>`.

Seeds holding all three repositories on 12 December 2026: iris.radicle.network, seed.radicle.at, seed.cielago.xyz,
seed.heptapod.dev, radicle.jarg.io, radicle.jobby.work, seed.pipapo.org, tsuchinoko.ovh, seed1.oak.radicle.garden,
seed2.oak.radicle.garden, thistle.levitte.org.

The node runs on the main AWS lab host (`/srv/qubes-lab/radicle/`, `README.md` there). Two different passphrases
are involved:

| Passphrase file | Protects |
|---|---|
| `RAD-PASSPHRASE.txt` (in the encrypted credentials bundle as `radicle/RAD-PASSPHRASE.txt`) | the Radicle key: node start and all sync scripts |
| `RESUME-PASSPHRASE.txt` (not stored anywhere public) | the encrypted credentials bundle `ops/secrets/` and the encrypted transcripts backups |

Start the node after a reboot with:

    ssh aws 'export PATH=$HOME/.radicle/bin:$PATH; read -r RAD_PASSPHRASE; export RAD_PASSPHRASE; rad node start' < RAD-PASSPHRASE.txt

Updates, each taking the Radicle passphrase on stdin:

| Script in `/srv/qubes-lab/radicle/` | Does |
|---|---|
| `sync-tracker.sh` | fast-forwards the audit mirror from GitHub `main`, then runs `sync-lfs.sh` (fetches all LFS objects from GitHub) and `sync-backups.sh` |
| `sync-backups.sh` | publishes the newest encrypted backup and the LFS snapshot when either changed |
| `sync-perf-review.sh` | fast-forwards the performance review mirror from its GitHub `main` |

Automations on the workstation run them: `aut_26a2158cd001Unbqq4cZ8vh8X3` every 2 hours (`ops_sync.py`, then
`sync-tracker.sh`, then `sync-perf-review.sh`) and `aut_269f96b0a001STMs4webKXFADS` every 6 hours
(`backup_transcripts.py`, then `sync-backups.sh`).
