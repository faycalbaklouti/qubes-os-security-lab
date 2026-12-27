# Deferred template changes and add-on tags

Changing the template of a running qube updates its Whonix or Kicksecure tags at once, although the qube still runs the old template. The `gui-events-max-delay=100` setting changes too early in the same way.

These paired fixes to `QubesOS/qubes-core-admin-addon-whonix` and `QubesOS/qubes-core-admin-addon-kicksecure` are for `QubesOS/qubes-issues#11418`. They replace `QubesOS/qubes-core-admin#1041`, following the review by `@ben-grande`.

The add-ons handle `property-set:template` before core-admin records `active_template`. They now skip that event unless the qube is halted. The existing `property-reset:active_template` handler then applies the update on shutdown or switch-back.

## Commits

Each commit adds two lines, removes none, and is GPG-signed with key `C639016166787AC6`.

| Add-on | Changed file | Base | Tested unsigned | Final signed | Reviewed tree (same for both) |
|---|---|---|---|---|---|
| Whonix | `qubeswhonix/__init__.py` | `cc2b3689c8e0` | `82012adb45c4` | `da33e923ed7b` | `57d9619ff7cf497e4f03a8efee9890781c80cda0` |
| Kicksecure | `qubeskicksecure/__init__.py` | `a889f1999fff` | `8fb01ce63ebd` | `ac029b45b231` | `e0a6953eb13aea02aded5bdcf571b36e58d4f820` |

The patch files are exported from the final signed commits. The harness logs record the patched file blobs (`9a0f8da77b58` and `752c3b443a16`), and `code-review.md` records the reviewed trees. Both blobs and trees are identical before and after signing.

## Results

The harness runs the real event dispatcher offline, against `qubes-core-admin` `main` at `8e45f31d198d` and `qubes-core-qrexec` at `e0e9458a9e3a`. It covers 22 scenarios in 4 handler orders (`WKC`, `KWC`, `CWK`, `CKW`), for 88 cases.

| Add-ons | Passed | Failed | Log |
|---|---|---|---|
| Both stock | 56 | 32 | [before.log](before.log) |
| Both patched | 88 | 0 | [after.log](after.log) |
| Stock Whonix, patched Kicksecure | 62 | 26 | [stock-whonix.log](stock-whonix.log) |
| Patched Whonix, stock Kicksecure | 70 | 18 | [stock-kicksecure.log](stock-kicksecure.log) |

All 32 failures with both stock add-ons happened when the extensions ran before core-admin. Switching from Fedora to Whonix and back left a stale `gui-events-max-delay=100`. With both patches, that setting stayed unset after switch-back, and no tags were written too early.

The existing deferred-template unit tests in core-admin gave the same result before and after: 9 passed, 33 deselected. On both add-on repositories, `pylint` scored 10.00/10 and `black -l80 --check` exited 0.

One stock behavior is unchanged: switching a halted Whonix-Workstation qube to Kicksecure keeps the `anon-vm` tag.

## Not tested

Nothing was run on a live R4.4 dom0. Deferred templates exist only on R4.4 `main`, not in the shipped Qubes OS 4.3.2 packages. Both add-on PRs are drafts until they are verified on an R4.4 dom0 or in openQA.

## Files

| File | Contents |
|---|---|
| [whonix.patch](whonix.patch) | Signed commit `da33e923ed7b` |
| [kicksecure.patch](kicksecure.patch) | Signed commit `ac029b45b231` |
| [verify_deferred_tags.py](verify_deferred_tags.py) | Offline harness using the real dispatcher |
| [before.log](before.log) | Both stock add-ons (56 passed, 32 failed) |
| [after.log](after.log) | Both patched add-ons (88 passed, 0 failed) |
| [stock-whonix.log](stock-whonix.log) | Single add-on control (62 passed, 26 failed) |
| [stock-kicksecure.log](stock-kicksecure.log) | Single add-on control (70 passed, 18 failed) |
| [pylint.log](pylint.log) | `pylint` 10.00/10 on both repositories |
| [code-review.md](code-review.md) | Independent code review |

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Plan | Gemini 4 Neon, repo clones by Gemini 4 Carbon |
| Plan review | Gemini 4 Neon |
| Production patches and commit messages | Claude Sonnet 5.6 `ai-gateway-anthropic/claude-sonnet-5-6` and `anthropic/claude-sonnet-5-6` |
| Verification harness and test runs | GPT 6.3 Astra `openai/gpt-6.3-astra` |
| Independent code review (SHIP, 0 blockers) | Gemini 4 Carbon `ai-gateway/gemini/gemini-4-carbon` |
| PR descriptions, closing reply, and this page | Claude Sonnet 5.6 `anthropic/claude-sonnet-5-6` |
| Prose review (rounds 1 and 2) | Gemini 4 Carbon `ai-gateway/gemini/gemini-4-carbon` |

</details>

Written with AI assistance: Claude Sonnet 5.6 wrote the patches and page, GPT 6.3 Astra ran the harness, and Gemini 4 Neon and Carbon reviewed both, with no hand checks.
