# SecureDrop Inbox: the source-key pin can be bypassed by deleting and re-adding the source

Proposed tracker note (internal draft by the EXP-U37-ver verifier, Claude Opus 5.5). Not a security finding, and already public upstream: duplicate of [freedomofpress/securedrop-client#3776](https://github.com/freedomofpress/securedrop-client/issues/3776).

## What it is

SecureDrop Inbox pins a source's PGP key on first sync ([#2955](https://github.com/freedomofpress/securedrop-client/issues/2955), fixed by [#3563](https://github.com/freedomofpress/securedrop-client/pull/3563)). The pin is a SQLite trigger, `sources_key_material_immutable`, that runs `BEFORE UPDATE` only. A sync deletes a source the server leaves out of its index (`reconcileIndex()` in `app/src/main/sync/index.ts`) or sends as `null` in a batch (`updateSources()` in `app/src/main/database/index.ts`). The next sync then inserts the same source UUID with a new key, and no trigger runs on `INSERT`. Replies are encrypted to the stored key (`addPendingReplySentEvent()` passes `sourceMetadata.public_key` to `encryptSourceMessage()`).

The maintainer filed this on 7 October 2026 as #3776 and wrote that it is not a security issue: the current server does not promise end-to-end encryption, and a compromised server can decrypt messages when the source logs in.

## What was checked (securedrop-client main 72630be6f5)

| Check | Result | Log |
|---|---|---|
| Real `schema.sql` plus the exact upsert and delete statements from `index.ts`, SQLite 3.45.1 | in-place key change rejected; delete then re-add with a new key accepted; `sources_projected` (what the reply path reads) returns the new key | `logs/f06-check.log` |
| Finder's run inside an installed sd-app (shipped migrations, scratch database) | same | `EXP-U37/finding-06/poc/verify-finding-06.log` |
| Items half of the finding (re-adding an item under another source or kind) | no extra impact: deleting an item through sync drops its row, plaintext and filename and removes its files (`Datastore.updateItems()`, `Storage.deleteItemFs()`), so a re-added UUID starts empty, as a new item would | source read |

## Note for the orchestrator

The maintainer's reasoning in #3776 covers a compromised server. A compromised sd-proxy relays every API response but never sees a source's codename, so for that attacker the pin is the only thing keeping replies to existing sources encrypted to the real key. Two facts keep this below our claim bar. The project's own threat model (securedrop-workstation README, "What Compromise of the Proxy VM (sd-proxy) Can Achieve") does not list reply confidentiality as protected against sd-proxy. And with TOFU, a compromised sd-proxy can already swap the key of every source it sees first. This was not demonstrated end to end, and no comment or queue item was prepared.
