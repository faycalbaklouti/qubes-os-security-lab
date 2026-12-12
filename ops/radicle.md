# Radicle mirrors

The audit repository and the encrypted backups are mirrored on the Radicle peer-to-peer network, so they stay
available without GitHub and without the workstation.

| Repository | RID |
|---|---|
| This audit repository (`qubes-os-security-lab`), mirror of GitHub `main` | `rad:z33Sbao1ngDKwEMumeHqbMKVU7EeW` |
| Encrypted backups (`qubes-audit-backups`): newest transcripts archive, split in parts, plus `SHA256SUMS` | `rad:z3qgVcFhcYubVpM9MhgYBan8LqREe` |

Publishing node: `did:key:z6MkfFLodFnnnrgbj75nDCtqDsbqQhw5N46RS5vf5n9TQXYk` (alias `faycalbaklouti-qubes-audit`).

Clone:

    rad clone rad:z33Sbao1ngDKwEMumeHqbMKVU7EeW
    git clone https://iris.radicle.network/z33Sbao1ngDKwEMumeHqbMKVU7EeW.git      # plain git, no Radicle tools
    git clone https://iris.radicle.network/z3qgVcFhcYubVpM9MhgYBan8LqREe.git      # backups; cat part-* > x.gpg

Web views: https://radicle.network/nodes/iris.radicle.network/rad:z33Sbao1ngDKwEMumeHqbMKVU7EeW (also on
seed.cielago.xyz, seed.heptapod.dev, radicle.jarg.io, radicle.jobby.work, seed.pipapo.org), and
https://app.radicle.at/nodes/seed.radicle.at/rad:z33Sbao1ngDKwEMumeHqbMKVU7EeW.

Seeds holding both repositories on 12 December 2026: iris.radicle.network, seed.radicle.at, seed.cielago.xyz,
seed.heptapod.dev, radicle.jarg.io, radicle.jobby.work, tsuchinoko.ovh, seed1.oak.radicle.garden,
seed2.oak.radicle.garden, thistle.levitte.org (seed.pipapo.org has the audit repository only).

The node runs on the main AWS lab host (`/srv/qubes-lab/radicle/`, `README.md` there). Its key is protected by its own
passphrase (kept in the encrypted credentials bundle, `radicle/RAD-PASSPHRASE.txt`). Start it after a reboot with:

    ssh aws 'export PATH=$HOME/.radicle/bin:$PATH; read -r RAD_PASSPHRASE; export RAD_PASSPHRASE; rad node start' < RAD-PASSPHRASE.txt

Updates: `/srv/qubes-lab/radicle/sync-tracker.sh` (fast-forward from GitHub `main`) and `sync-backups.sh`
(newest encrypted backup) take the Radicle passphrase on stdin.
