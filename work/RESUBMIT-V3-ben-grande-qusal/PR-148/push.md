# push.md: ben-grande/qusal#148 (pr-revision)

Three new commits replace the one commit of the PR, plus a new body. The title stays. Nobody asked for this change (ben's three review threads of 11 Dec were answered on 12 Dec), so there is no reply.

| | |
|---|---|
| PR | https://github.com/ben-grande/qusal/pull/148 |
| head branch | `fix/wireguard-endpoint-ssh-agent-audiovm` on the fork `faycalbaklouti/qusal` |
| base | `main`, `ec65bd82b62600d336563e4462609b6831d3f84b` (`git ls-remote`, 16 Dec 07:3x UTC), which is the parent of the first commit |
| PR head seen | `5d329b7a163b64f1c02011f53eee2f5e10adc0e8` (`git ls-remote` of `refs/pull/148/head` and of the fork branch, 16 Dec; GitHub snapshot of 07:20Z, PR `updatedAt` 2026-12-12T13:47:43Z) |
| new commits | `8baf43dd` fix: validate WireGuard Endpoint in qvm-wireguard, `90bd9f55` fix: limit the no-DNS drop to client port 53, `bbd72b9c91e155eaef686cb5ef965d0f34079efc` fix: let audio qubes receive audiovm events; unsigned, author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, trailer `For: https://github.com/ben-grande/qusal/issues/147` only |
| tree | `effefb8824fdecc07512eacb74ab3761871b7edf`, the tree of the clean shape round 5 (`COUNCIL/RESUBMIT-V3-ben-grande-qusal-PR-148/round-5/TREE`) and of the end-to-end run |
| bundle | `qusal-pr148-r5-effefb88.bundle`: `refs/heads/fix/wireguard-endpoint-ssh-agent-audiovm-r5` at `bbd72b9c`, prerequisite `ec65bd82` (`git bundle verify` in a clone of upstream: ok) |
| body | `body.md`, which replaces the whole description; `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3bb808c68067cdd811906d46602e54638730b87a/proofs/ben-grande__qusal__148-v3/README.md` is the proof folder `proof-for-publish/ben-grande__qusal__148-v3/` |

Before the push, check that nothing moved:

```
git ls-remote https://github.com/ben-grande/qusal refs/pull/148/head refs/heads/main
# 5d329b7a163b64f1c02011f53eee2f5e10adc0e8 and ec65bd82b62600d336563e4462609b6831d3f84b
```

Also check that #148 has no new comment or review after 2026-12-12T13:47:43Z. If `main` changed `salt/sys-wireguard`, `salt/sys-audio` or `salt/sys-usb`, or ben commented, hold the item.

The push: sign each of the three commits with the same tree and message (the signed head must still have tree `effefb8824fdecc07512eacb74ab3761871b7edf`), then push the bundle's `fix/wireguard-endpoint-ssh-agent-audiovm-r5` to the fork's `fix/wireguard-endpoint-ssh-agent-audiovm` with `--force-with-lease=refs/heads/fix/wireguard-endpoint-ssh-agent-audiovm:5d329b7a163b64f1c02011f53eee2f5e10adc0e8`. Then set the body in place, with no comment.

Diff against `main`: the posted head has 5 files changed, 41 insertions(+), 12 deletions(-); this revision has 4 files changed, 30 insertions(+), 13 deletions(-). The `bitcoin-clinet` typo fix left the PR and is a tracker note (`TRACKER-NOTE-bitcoin-client-tag.md`).
