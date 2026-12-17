# N3 review: commit-message change for QubesOS/qubes-app-linux-usb-proxy#65

Shape round 4 (critic GPT 6.3 Astra, tree 642897d892276198766e2c2bbf492238a79b32f6, VERDICT ship) left one point, N3. The message of the first commit said ", so only the caller reports a successful attach or detach". That doesn't hold for a port that isn't in the cache yet: `on_qdb_change` (qubesusbproxy/core3ext.py) holds back changes only for `port_id in cache`, so a port first discovered during an attach can still produce a second `device-attach`.

Writer of this change: Claude Opus 5.5 (anthropic/claude-opus-5-5), lane RESUBMIT-V3-app-linux-usb-proxy-2, 17 Dec 2026. No code or test changed, and council.py was not run again.

## What changed

- The message of commit 1 (old 0fff5af, new 3fdfe2a). The clause is cut, and the hold sentence is narrowed to the code: "While a call runs on a port that is already in the cache, the QubesDB watch holds back attachment changes of that port." The old sentence said the watch holds back changes of the port with no condition, which is broader than the code. The rest of the message is unchanged.
- Commits 2 and 3 have byte-identical messages (checked with `cmp` on `git cat-file commit`). They get new IDs only because their parent changed: 92bb842, a7c7646.
- PR body (`body.diff`): "defers changes to that port so only the caller reports the attach or detach" becomes "defers changes to that port if it is already in the cache".
- The reply to ben's events thread (`reply-events.final.diff`, original against the current text): "so only the caller sends the event" is cut, and one sentence states the remaining gap. The version the first N3 review saw is `reply-events.reviewed.md`; see "Revision after N3-REVIEW" below.
- FACTS.md (internal, not posted; `FACTS.diff`): the same clause narrowed the same way.
- The attach and detach replies don't repeat the claim and were not changed.

Not changed, for the reviewer to judge: line 9 of the proof README (`proof-for-publish/QubesOS__qubes-app-linux-usb-proxy__65-review-17dec/README.md`) says "While a call runs, the QubesDB watch holds back attachment changes of that port", without the cache condition. It doesn't repeat the "only the caller" claim, and its line 37 states the gap.

## Hashes

| | old | new |
|---|---|---|
| head | 1d44ef04c68f6f643c6289d1c8e6cea42bc7a741 | a7c7646981f45eea494770b6ef68888299265dd3 |
| commits | 0fff5af, ab3c29a, 1d44ef0 | 3fdfe2a, 92bb842, a7c7646 |
| per-commit trees | 86a6ae6f, f23d6ed8, 642897d8 | 86a6ae6f, f23d6ed8, 642897d8 |
| final tree | 642897d892276198766e2c2bbf492238a79b32f6 | 642897d892276198766e2c2bbf492238a79b32f6 |
| `git diff origin/main <head>` sha256 | 19be5361...f814 | 19be5361...f814 |
| bundle sha256 | ffc7f41a...7165 | ccd5382ab63f0aeacacab0a244856f95ad7e43a530ffbf39b886bd2048ce9be8 |
| body.md sha256 | 3bce53be...2f5e | 690ed80fcd050c79cdef1c2658e5cde8f94e4088bca41dd9e02d573d02f7609a |
| reply-events.final.md sha256 | e5d0380e...c4d8 | fcd522aa7eeffe085365d12e873e8bc651201b26dcb85b2151eef0b7c5e29e9e (after N3-REVIEW; the reviewed version was 8cd172cd...480e) |

Author, committer and both dates are kept from the old commits (faycalbaklouti noreply, 17 Dec 15:31:22 UTC). The commits are unsigned and carry no trailers. The old head is kept as branch `n3-old-1d44ef0` in the lane checkout.

## Files

- `commit-messages.old.txt`, `commit-messages.new.txt`, `commit-messages.diff`: `git log --reverse --format='=== commit %h (tree %T)%n%B' origin/main..<head>`. The old file is byte-identical to round 4's inputs/commit-messages.txt (sha256 0d93ea37...2403).
- `msg1.new.txt`: the new message of commit 1.
- `body.old.md`, `body.new.md`, `body.diff`; `reply-events.final.old.md`, `reply-events.final.new.md`, `reply-events.final.diff`; `FACTS.old.md`, `FACTS.new.md`, `FACTS.diff`.
- `reply-events.reviewed.md`, `reply-events.review-fix.diff`: the reply as the first N3 review saw it, and the change made after that review.
- `style-check-reply-events-r2.txt`: `style-check --kind reply` on the revised reply, 0 failures and 0 warnings.
- `style-check.txt`: commit-msg on all three messages, shape on the branch, pr-body on body.md and reply on the events reply. All have 0 FAIL. The shape check has the same two WARNs as round 4 (size and test ratio), because the code is unchanged.
- `attached-device-backend-port.old.bundle`: the bundle before this change.
- `TREE.txt`: the final tree and the new head.

## Revision after N3-REVIEW

The first review (GPT 6.3 Astra, RESUBMIT-V3-app-linux-usb-proxy-2-N3-REVIEW/VERDICT.md) passed the commit messages and the PR body. It asked for three changes on line 1 of the events reply. The writer was Claude Opus 5.5 (anthropic/claude-opus-5-5), this lane, 17 Dec ~18:40Z. Commit messages, body and tree were not changed (tree still 642897d892276198766e2c2bbf492238a79b32f6, head a7c7646).

| review point | change |
|---|---|
| drop the timing and the certainty of the gap | "an attach that starts in the milliseconds between a plug and the QubesDB watch still sends one extra device-attach" becomes "the watch can report an attach on an uncached port it first sees during the call, and the caller then reports the same attach". This matches `on_qdb_change` at a7c7646: the hold applies only to `port_id in cache`, so an uncached port goes through `device_list_change` during the call, and core-admin sends device-attach after a successful pre-attach. |
| remove "as before" and "still" | both are cut ("One gap is left as before:" becomes "One gap is left:"). |
| cut ", so it sends no second event" | cut. The sentence now ends "holds that port's cached value." |

The opening "the cache changes only after the call succeeds" is kept. The review notes that it describes the handler's own write, and the gap sentence now names the case where the watch writes first.

Not changed, for the reviewer and the orchestrator: the proof page's "Not covered" paragraph (`proof-for-publish/QubesOS__qubes-app-linux-usb-proxy__65-review-17dec/README.md`, line 37) still says "One gap is left as it was before this revision: if an attach starts in the milliseconds between a plug and the QubesDB watch, it still sends one extra `device-attach`." The review's first two points apply to it the same way, and the reply links that page. Proposed wording, if the orchestrator wants it changed: "One gap is left: the QubesDB watch can report an attach on a port that isn't in the cache yet and that it first sees during the call, and the caller then reports the same attach."

## Revision after N3-REVIEW-2

The re-review (GPT 6.3 Astra, RESUBMIT-V3-app-linux-usb-proxy-2-N3-REVIEW-2/VERDICT.md) confirmed the three earlier cuts. It found that the opening "Yes, the cache changes only after the call succeeds." claims too much: the watch can fill an uncached entry during the call, and a failed call on a cached port can leave a real detach that the comparison records. The writer was Claude Opus 5.5 (anthropic/claude-opus-5-5), this lane, 17 Dec ~19:20Z. Commit messages, body and tree were not changed (tree still 642897d892276198766e2c2bbf492238a79b32f6, head a7c7646).

The opening is limited to the handlers' own writes, as the review suggested: "Yes, the attach and detach handlers update the cache only after the call succeeds." This matches the code at a7c7646: `on_device_attach_usb` and `on_device_detach_usb` write `devices_cache` only in the `else:` branch of their `try` (qubesusbproxy/core3ext.py:751-752 and 784-785). The rest of the reply is unchanged.

Files: `reply-events.reviewed-2.md` (the version the re-review saw), `reply-events.review-2-fix.diff` (this change), `reply-events.final.new.md` and `reply-events.final.diff` (current text, and the diff against the original), `style-check-reply-events-r3.txt` (`style-check --kind reply`: 0 failures, 0 warnings). reply-events.final.md sha256 is now 6967c0e0bf666ad36bb639d9b3af526ba631b8cf8dd0b22f949b496a2ca66bdf.
