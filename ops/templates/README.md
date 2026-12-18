# Templates for the files that hold secrets

The setup reads its credentials from a few small files that are never published. Each template in `home/` stands for
one of them, with every secret replaced by a named placeholder in angle brackets. Copy a template to the path below,
put your own values in place of the placeholders, and make the file readable by you only (`chmod 600`).

| Template | Put it at | Read by |
|---|---|---|
| `home/aws.example` | `~/aws`, plus `~/aws2` and so on for more AWS accounts | `ops/tools/cloud/awsops.py`, `ops/tools/egress_allow.py`, `ops/tools/cloud/aws_lab_launch.py` |
| `home/github.example` | `~/ghub` | every tool that calls the GitHub API or pushes to the tracker |
| `home/hetzner.example` | `~/hetzner` | `ops/tools/egress_allow.py` (firewall of the lane runner) |
| `home/ovh.example` | `~/ovh`, plus `~/ovh3` and so on for more OVH accounts | `ops/tools/cloud/cloud.py` and the `ovh_*.py` tools |
| `home/matrix-org-tok.example` | `~/matrix-org-tok` | `ops/tools/matrix/matrix_bot.py` |
| `home/.proton.example` | `~/.proton` | nobody; a note of the Proton login you give `hydroxide auth` once |
| `home/.gitconfig.example` | `~/.gitconfig` | git: commit author and signing key |
| `home/.config/qubes-style-denylist.example` | `~/.config/qubes-style-denylist` | the style checker in `skills/qubes-description-quality/tools/` |
| `home/.config/qubes-private-correspondents.example` | `~/.config/qubes-private-correspondents` | `ops/tools/ops_sync.py` |
| `home/sec/ledger/egress.conf.example` | `~/sec/ledger/egress.conf` | `ops/tools/egress_allow.py` |
| `home/sec/ledger/work_sync.exclude.example` | `~/sec/ledger/work_sync.exclude` (optional) | `ops/tools/work_sync.py` |
| `../omo/templates/auth.json.example` | `~/.omo/agent/auth.json` | omo: one API key per model provider |

Three more secrets have no template because their own tools create them. `hydroxide auth <address>` writes
`~/.config/hydroxide/auth.json` and prints the bridge password, which goes in `~/.config/hydroxide/bridge.pass`.
`gpg --quick-generate-key` makes the commit-signing key; add its public half to your GitHub account. `ssh-keygen -t
ed25519` makes the SSH keys that `ops/ssh-config.example` names; authorize each one on the hosts it reaches.
