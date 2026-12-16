# push.md: QubesOS/qubes-core-admin#1041 (pr-keep)

Nothing to push. The code and the commit stay exactly as they are on the PR. The only change on GitHub is one in-place edit of the PR body with `body.md`. The title stays `Set active_template before template changes [bug:low]`.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-core-admin/pull/1041 |
| head branch | `fix/active-template-pre-set` (our fork) |
| base | `main`, `fb2b66d8a11b8d11ded97decce978ce9b18c6f28` |
| head commit | `452403495fddb4c46c5c7d771faad1281c508740`: author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailer |
| tree | `38f107f496626a5c92541174a4bcc3f8f54e8b49` |
| last activity by someone else | 2026-12-15T23:22:44Z (ArrayBolt3's comment 7753200583). The user's own comment 7753553696 at 23:39:19Z came later. |

Don't amend, rebase, re-sign, split or force-push `45240349`. ben-grande's inline objection to writing in `pre-set` is open, and our 15 Dec comment asked him whether to close the PR. This lane's shape round (GPT 6.3 Astra) also answered "shrink" to no core-admin change. So no code goes out until the maintainer answers. The body edit fixes only the text: the security-grounds paragraph under a `[bug:low]` tag, which the user flagged on the PR, plus the 15 Dec layout.

Before the body edit, check that nothing moved:

```
git ls-remote https://github.com/QubesOS/qubes-core-admin refs/pull/1041/head   # 452403495fddb4c46c5c7d771faad1281c508740
git ls-remote https://github.com/QubesOS/qubes-core-admin refs/heads/main       # fb2b66d8a11b8d11ded97decce978ce9b18c6f28 (or later; nothing to rebase)
```

Also check that no comment or review by someone else is newer than 2026-12-15T23:22:44Z. If ben-grande or another maintainer answered the close question, follow that answer instead: if they want the PR closed, drop this item; if they want it kept with changes, hold this item for a code revision.

Proof: publish `proof-for-publish/QubesOS__qubes-core-admin__deferred-template-tags/` under the same name, `proofs/QubesOS__qubes-core-admin__deferred-template-tags/`. It is a copy of the published folder with every file byte-identical except README.md. In README.md, the "compromised qube" sentence becomes the policy-effect sentence of the #11418 issue edit, one "isn't a security issue" sentence from that edit is added, the old `Models used:` line goes (the pipeline writes the per-step table from the item's `models`), and the one-sentence disclosure ends the page. Then replace https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c57aee7243dbea6948def834e86f847346efc571/proofs/QubesOS__qubes-core-admin__deferred-template-tags/README.md in `body.md` with the permalink of that README at the new tracker commit.

No reply is owed: nobody asked for a change. The user's comment on the PR announced this body fix.
