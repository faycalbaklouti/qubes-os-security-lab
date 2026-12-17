# push.md: QubesOS/qubes-app-linux-usb-proxy#65 (pr-revision, answers ben-grande's review of 17 Dec)

This revision answers ben-grande's review 6388377284 (17 Dec 09:30 UTC), and it replaces the branch's history.
- The first two commits of the current head (the reapply of fbe494a and the backend fix) are squashed into one commit, as ben allowed.
- The undo-on-failure commit is replaced by a commit that updates the cache only after attach or detach succeeds, and that commit now comes first.
- The tests are reworked.

The title stays the same, so there is no `title_file`. The body is new. There is no `reply_file`. The three review threads get one reply each from the separate items `-reply-attach`, `-reply-detach` and `-reply-events`, all posted after this push.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/65 (open) |
| head branch | `fix/attached-device-backend-port` on the fork `faycalbaklouti/qubes-app-linux-usb-proxy` |
| base | `main`, upstream `9d4e53d72a82f9a7f2f65bea5c2ec9037e78d6c2`, which is the parent of the new commits |
| PR head seen | `227e4adc95eee1a292a3d31cfb4ed9e96c27f78a` (anonymous API, 17 Dec 14:37 UTC: open, updated 09:30:03Z, CI pipeline success; nothing posted after ben's review at 09:30 UTC) |
| new commits | `3fdfe2a` `q-dev: update the cache after attach or detach succeeds` (tree `86a6ae6f`), `92bb842` `q-dev: list attachments from the cache again` (tree `f23d6ed8`: fbe494a with the backend fix, one commit authored by us), `a7c7646` `q-dev: add tests for attachments listed from the cache` (tree `642897d8`). Author and committer are faycalbaklouti on all three. They are unsigned and have no trailers. |
| head | `a7c7646981f45eea494770b6ef68888299265dd3` |
| tree | `642897d892276198766e2c2bbf492238a79b32f6`. Shape round 3 reviewed tree 39411d8b and said shrink. Its two removals give this tree, and shape round 4 on it said ship. Its point N3 changed only the message of the first commit (old head `1d44ef0`, same trees); GPT 6.3 Astra reviewed that change in N3-REVIEW, N3-REVIEW-2 and N3-REVIEW-3, and the last pass found nothing left. |
| bundle | `attached-device-backend-port.bundle` (sha256 `ccd5382ab63f0aeacacab0a244856f95ad7e43a530ffbf39b886bd2048ce9be8`): `refs/heads/fix/attached-device-backend-port` at `a7c7646`, prerequisite `9d4e53d` (upstream main) |
| body | `body.md`, which replaces the whole description. Its proof link points to the republished `proofs/QubesOS__qubes-app-linux-usb-proxy__65-review-17dec/README.md`: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9823495b4aa198eaf2776e231015b1254913fbea/proofs/QubesOS__qubes-app-linux-usb-proxy__65-review-17dec/README.md |

Before the push, check that nothing moved:

```
git ls-remote https://github.com/QubesOS/qubes-app-linux-usb-proxy refs/pull/65/head   # still 227e4adc95eee1a292a3d31cfb4ed9e96c27f78a
git ls-remote https://github.com/QubesOS/qubes-app-linux-usb-proxy refs/heads/main     # still 9d4e53d72a82f9a7f2f65bea5c2ec9037e78d6c2
```

If main moved, hold the item: the branch must be rebased and tested again. Hold it too if anyone posted on #65 after 17 Dec 09:30 UTC, or if ben-grande or marmarek asked for something else.

The push: sign the three commits with the same trees, messages and authors (all three are ours). Then push with `--force-with-lease=refs/heads/fix/attached-device-backend-port:227e4adc95eee1a292a3d31cfb4ed9e96c27f78a`. After the push, `git rev-parse HEAD^{tree}` on the branch must be `642897d892276198766e2c2bbf492238a79b32f6`. Then set the body in place, and post the three replies from their own items in their threads.
