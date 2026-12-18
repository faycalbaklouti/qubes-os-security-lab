# `copy_pub_key_to_usb` tests behind freedomofpress/securedrop-workstation#2070

The unit tests ran outside SecureDrop Workstation with a stub qube. The USB path test with a space fails upstream with `export cancelled` and passes with both fixes, `sdw-v1` and `sdw-v2`. In the full test suite, upstream and `sdw-v1` had the same 3 failures, 120 passes and 18 skips.

The live tests on Qubes OS 4.3.2 are in [freedomofpress__securedrop-workstation__2071](../freedomofpress__securedrop-workstation__2071/README.md), for the first PR head, and in [freedomofpress__securedrop-workstation__2071-revision](../freedomofpress__securedrop-workstation__2071-revision/README.md), for the revised branch that the issue now links.

## Result

| Log | Upstream `src/securedrop-workstation` | `sdw-v1` | `sdw-v2` |
|---|---|---|---|
| USB path test | 1 failed, 1 passed (`export cancelled`) | 2 passed | 2 passed |
| Full test suite | 3 failed, 120 passed, 18 skipped | the same 3 failed, 120 passed, 18 skipped | not run |
| `ruff` | `All checks passed!` | `Found 10 errors.` | not run |

Both trees fail `test_legacy_config_is_migrated` and the two cases of `test_replaces_blank_template_without_asking`.

## Files

- [`securedrop-usb-path.log`](securedrop-usb-path.log), 187 bytes: the USB path test on the three trees.
- [`securedrop-pytest.log`](securedrop-pytest.log), 3007 bytes: the full test suite on upstream and `sdw-v1`.
- [`securedrop-ruff.log`](securedrop-ruff.log), 456 bytes: `ruff` on upstream and `sdw-v1`.

Only host names, addresses and instance IDs would be replaced for publication.

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier steps by models this record does not name.

Written with AI assistance.
