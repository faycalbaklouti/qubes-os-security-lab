# REYNIR-20-rebase: rebase of reynir/qubes-mirage-ssh-agent#20 on master after #18

Not before 2026-12-15T08:33:00Z (a day after reynir's comments on #19, our rule after a maintainer's review).

## What changes

- #20 conflicts with master since #18 (palainp, "update to newer mirage", merged 2026-12-14T08:17:42Z) changed the
  neighbouring `Flow.write` line in `unikernel.ml`.
- The rebased commit keeps only the prefix fix, byte for byte the same hunks as the current head `af8e68b`. The 4-line
  length wrapper is dropped because reynir agreed on #19 that the length check "likely belongs to ocaml-ssh-agent"
  (https://github.com/reynir/qubes-mirage-ssh-agent/issues/19#issuecomment-7692450422), and our reply there says we'll
  send it to ocaml-ssh-agent. `range-diff-vs-af8e68b.txt` shows exactly that.
- Commit message: the length paragraph is gone, the format sentence now cites QubesOS/qubes-core-qrexec@8462c4cb, and
  `Fixes #19` became `Refs #19`, because the length point of #19 is no longer fixed in this repository.

| | |
|---|---|
| bundle | `REYNIR-20-rebase.bundle` (complete history, sha256 `1cc8dca30e7061e5c1e4f59af9c246c703e56789cd0b1d621004745c7cca85a7`) |
| ref in bundle | `refs/heads/fix/qubes41-service-and-frame-bounds-rebased` -> `0e084a3629319d7466fcd5038436c24de9be83cd` |
| parent | upstream master `2ea4df8832ca93370d51ca3850411a7ce1d581e3` |
| tree | `fb398deda93b213804c1836f8f7da4e79dec1400` |
| author | `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, author date kept `2026-12-12T14:28:23Z`; unsigned |
| PR head to replace | `af8e68bf2369cf660a5c8c6a0e32dc7abe6a0d97` on `faycalbaklouti/qubes-mirage-ssh-agent` branch `fix/qubes41-service-and-frame-bounds` |
| tested | `test-log.txt` (build in container + bare-metal Qubes OS 4.3.2 run, master vs this commit) |

## Before pushing

1. Re-read #19 and #20 live. Post REYNIR-19-reply first; it announces this rebase. If reynir has answered in a way that
   changes the plan (for example he wants the length check kept here until ocaml-ssh-agent has it), hold this item.
2. Check that the follow-up PR to reynir/ocaml-ssh-agent with the length check is queued or sent; dropping the wrapper
   here is only right if the check really goes there (see SUMMARY.md, follow-up).
3. `git ls-remote https://github.com/reynir/qubes-mirage-ssh-agent refs/heads/master` must still print `2ea4df8...`.
   If master moved, the change only touches lines 6 and 18-19 of `unikernel.ml`; rebase, rebuild and retest first.
4. `git ls-remote https://github.com/faycalbaklouti/qubes-mirage-ssh-agent refs/heads/fix/qubes41-service-and-frame-bounds`
   must still print `af8e68b...`.
5. Publish `proof-for-publish/reynir__qubes-mirage-ssh-agent__20-rebase/` and put its permalink in `pr-body.md` in
   place of `PROOF_PERMALINK`.

## Push

```sh
git clone https://github.com/faycalbaklouti/qubes-mirage-ssh-agent r20 && cd r20
git fetch /srv/qubes-lab/runs/completion-20261212/REYNIR-19-REPLY/rebase/REYNIR-20-rebase.bundle \
  fix/qubes41-service-and-frame-bounds-rebased:r20-rebased
git checkout r20-rebased
git log -1 --format='%H %an <%ae> %aI'   # 0e084a36... faycalbaklouti <133955468+...> 2026-12-12T14:28:23+00:00
git -c user.name=faycalbaklouti -c user.email=133955468+faycalbaklouti@users.noreply.github.com \
  commit --amend --no-edit --gpg-sign=C639016166787AC6
git rev-parse HEAD^{tree}                # must still be fb398deda93b213804c1836f8f7da4e79dec1400
git push --force-with-lease=fix/qubes41-service-and-frame-bounds:af8e68bf2369cf660a5c8c6a0e32dc7abe6a0d97 \
  origin HEAD:fix/qubes41-service-and-frame-bounds
```

## After pushing

- Retitle #20 to `Accept Qubes 4.1+ service format [bug:mid]` (the length limit is no longer in it).
- Replace the body with `pr-body.md` (describes the branch as it is now; the tested commit `0e084a3` has the same tree
  as the signed one).
- No separate comment on #20: the reply on #19 already says what changed, and the body carries the details.
- Log the action with `log_action.sh`.
