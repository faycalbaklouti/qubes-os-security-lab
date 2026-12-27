# QubesOS/qubes-app-linux-usb-proxy#65 rebase proof

Rebase of the fix onto `main` at `7c09f19ec5` and squash of the two fix commits.

## Commits

- `39a8dddd8db9` (`qubesusbproxy/core3ext.py`), signed with GPG key `C639016166787AC6`
- `f114206bdf27` (`qubesusbproxy/tests.py`), signed with GPG key `C639016166787AC6`

Tree: `e2bbbb8d755e1e774c732506660bb00812357267`

`test-sequence.log` and `code-review.md` record the identical pre-signing commits `c32c787f4caf` and `d189a2844f21` on the same reviewed trees. The staged `0001` and `0002` patch files in this folder are exported from the signed commits.

## Test results

| Arm | Passed | Failed |
| --- | --- | --- |
| `main` | 18 | 0 |
| Fix commit only | 18 | 0 |
| Branch tip | 25 | 0 |
| New tests on `main` | 19 | 6 |
| Reverted `core3ext.py` to `main` | 19 | 6 |

## Not re-run

The bare-metal Qubes OS 4.3.2 test with `dummy_hcd` ran on the 17 Dec build and was not re-run since the fix logic is unchanged beyond keeping `7c09f19ec5`'s guards. Cherry-picking `39a8dddd8db9` onto `release4.3` (`4.3.8`) or shipped `v4.3.6` conflicts in `on_device_attach_usb` because those branches use `modify_qrexec_policy` instead of `main`'s `allow_usb_service`.

## Files

- [code-review.md](code-review.md)
- [0001-q-dev-list-attachments-from-the-cache-again.patch](0001-q-dev-list-attachments-from-the-cache-again.patch)
- [0002-q-dev-add-tests-for-attachments-listed-from-the-cache.patch](0002-q-dev-add-tests-for-attachments-listed-from-the-cache.patch)
- [test-sequence.log](test-sequence.log)
- [guard-replay.log](guard-replay.log)
- [lint.log](lint.log)

<details><summary>Models used</summary>

- Original fix and bare-metal test (17 Dec): Claude Opus 5.5 (`anthropic/claude-opus-5-5`)
- Original review (17 Dec): GPT 6.3 Astra (`openai/gpt-6.3-astra`)
- Rebase, squash, unit and lint checks: GPT 6.3 Astra (`openai/gpt-6.3-astra`)
- Squashed commit messages: Claude Sonnet 5.6 (`ai-gateway-anthropic/claude-sonnet-5-6`, initial) and Claude Sonnet 5.5 (`ai-gateway-anthropic/claude-sonnet-5-5`, final)
- Independent code review of the rebase: Gemini 4 Carbon (`ai-gateway/gemini/gemini-4-carbon`)
- PR description update, reply and this page: Claude Sonnet 5.6 (`anthropic/claude-sonnet-5-6`)
- Prose review, rounds 1 and 2: Gemini 4 Carbon (`ai-gateway/gemini/gemini-4-carbon`)

</details>

Written with AI assistance: Claude Opus 5.5 wrote the fix, GPT 6.3 Astra rebased and tested it, Claude Sonnet 5.5 and 5.6 wrote messages and text, and Gemini 4 Carbon reviewed both, with no check by hand.
