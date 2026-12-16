# RESUBMIT-V3-reynir-qubes-mirage-ssh-agent-PR-20: revision of reynir/qubes-mirage-ssh-agent#20

## What changes

- Rebased on master `2ea4df8832ca93370d51ca3850411a7ce1d581e3` (after #18, which conflicted with the old head).
- Prefix fix only: the handler accepts `QUBESRPC qubes.SshAgent` followed by `+` or a space. The 4-line length
  wrapper of the old head is dropped (reynir on #19: the limit "likely belongs to ocaml-ssh-agent").
- Commit message says `Refs #19`; the body ends `Related to #19` (the length point of #19 stays open).
- Retitle to `Accept the Qubes 4.1+ service name [bug:mid]` (title.txt) and replace the body with body.md after
  https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0937986807d91d34a0abb2033353fe30b7af645d/proofs/reynir__qubes-mirage-ssh-agent__20-v3/README.md is replaced by the permalink of the published proof folder.

| | |
|---|---|
| bundle | `RESUBMIT-V3-reynir-qubes-mirage-ssh-agent-PR-20.bundle`, sha256 `f76645ca59163bd0228186e05fc647fe838e61039027474c93389e5ed7577f93` |
| ref in bundle | `refs/heads/fix/qubes41-service-and-frame-bounds` -> `66ea7d8c6ddd30fec37e544b422e78d556a312cf` |
| tree (shape round 3, ship) | `5233894b14f67deb97d2e4b0ff5db4b7f1c8f630` |
| parent | `2ea4df8832ca93370d51ca3850411a7ce1d581e3` |
| author and committer | `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned, no trailers |
| PR head to replace | `af8e68bf2369cf660a5c8c6a0e32dc7abe6a0d97` |
| proof | `proof-for-publish/reynir__qubes-mirage-ssh-agent__20-v3/` in this lane dir |

## Before pushing

1. `git ls-remote https://github.com/reynir/qubes-mirage-ssh-agent refs/heads/master` prints `2ea4df8...`.
2. `git ls-remote https://github.com/faycalbaklouti/qubes-mirage-ssh-agent refs/heads/fix/qubes41-service-and-frame-bounds`
   prints `af8e68b...`.
3. Re-read #19 and #20 live; if reynir has asked to keep the length check here, hold.

## Push

```sh
git clone https://github.com/faycalbaklouti/qubes-mirage-ssh-agent r20 && cd r20
git fetch /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-reynir-qubes-mirage-ssh-agent/PR-20/RESUBMIT-V3-reynir-qubes-mirage-ssh-agent-PR-20.bundle \
  fix/qubes41-service-and-frame-bounds:r20-v3
git checkout r20-v3
git -c user.name=faycalbaklouti -c user.email=133955468+faycalbaklouti@users.noreply.github.com \
  commit --amend --no-edit --gpg-sign=<judge key>
git rev-parse HEAD^{tree}   # must be 5233894b14f67deb97d2e4b0ff5db4b7f1c8f630
git push --force-with-lease=fix/qubes41-service-and-frame-bounds:af8e68bf2369cf660a5c8c6a0e32dc7abe6a0d97 \
  origin HEAD:fix/qubes41-service-and-frame-bounds
```

No comment on #20: nobody asked for the change, and the body describes the branch.
