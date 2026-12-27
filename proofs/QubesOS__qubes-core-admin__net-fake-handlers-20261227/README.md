# QubesOS/qubes-core-admin: net.fake-* address override validation never runs

Setting a qube's override IP address, gateway, or netmask through the Admin API stores the value without validation, because the handlers that check it listen for events qubesd never emits. On unmodified Qubes OS 4.3.2 (qubes-core-dom0 4.3.51-1.fc41), `qvm-features test-vm net.fake-ip '10.137.0.22}accept;#'` exits 0 and becomes the qube's `visible_ip`. The validation was added in 2021 (commit `d95b42df`, QSB-066) and has not run since. The pull request is [QubesOS/qubes-core-admin#PR_NUM](https://github.com/QubesOS/qubes-core-admin/pull/PR_NUM) for [QubesOS/qubes-issues#ISSUE_NUM](https://github.com/QubesOS/qubes-issues/issues/ISSUE_NUM).

## Result

| Check on unmodified Qubes OS 4.3.2 dom0 | Result |
|---|---|
| set `net.fake-ip` to `10.137.0.22}accept;#` | exit 0, value stored |
| read `visible_ip` back | `10.137.0.22}accept;#` |
| set `net.fake-gateway` to `bad;gw` | exit 0, value stored |
| set `net.fake-netmask` to `bad;nm` | exit 0, value stored |

The patched side was not run live in dom0. The live run timed out (exit 124) while applying the patch. The fix is proven by the unit tests below, and the live BEFORE run above stands on its own.

<details><summary>Unmodified Qubes OS 4.3.2 dom0 BEFORE trace</summary>

From `live-qubes-4.3.2-before.log`:

```text
Qubes release 4.3.2 (R4.3)
qubes-core-dom0-4.3.51-1.fc41.noarch
DOM0_KSM=0
=== STEP 1: BEFORE (unmodified Qubes OS 4.3.2 qubesd) ===
BEFORE_IP_RC=0
BEFORE_VISIBLE_IP=10.137.0.22}accept;#
BEFORE_GW_RC=0
BEFORE_NM_RC=0
```

</details>

## Cause and fix

The feature container fires `domain-feature-pre-set:` and `domain-feature-set:` events, plus a delete event under the same prefix. Its keyword arguments are `feature` and `value`. The handlers in the network mixin at base 8e45f31d198d5e70a991e77ab38395ea60424ada listen for the unprefixed feature-pre-set and feature-set events and take arguments named `name` and `newvalue`, so none of them fires. The same registrations are on `origin/release4.3` (version 4.3.56).

The fix registers the handlers for the events qubesd emits, including deletion. Invalid values raise `QubesValueError` and leave the stored value unchanged. Empty values clear an override, and non-ASCII digit netmasks are rejected. Changing or deleting `net.fake-ip` or `ipv6` resets the visible properties and reloads connected IPs on a running net qube.

## Commits

Base: `8e45f31d198d5e70a991e77ab38395ea60424ada` on `origin/main`. Branch: `fix/net-fake-feature-handlers`.

- `009cfa76cffa5d81ed3197b5201cd9a4d20716a0` Fix validation of net.fake-* features
  - changes `qubes/vm/mix/net.py` (+40/-29)
  - tree `6e8ad5dc75755cffaa35eaa33caceacfd414c0c5`
- `638dff2aaf57c340ccfef617cc7b321c2469f809` tests: validate net.fake-* feature handlers
  - changes `qubes/tests/vm/mix/net.py` (+150/-0)
  - tree `a7d11ac76f4e7cde98b8582f87f02b5797262d7c`

## Unit tests

```text
Base 8e45f31d + test commit: 2 failed, 13 passed, 1 skipped
  FAILED qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_190_net_fake_features
  FAILED qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_191_net_fake_ip_reloads_connected_ips
Fix commit 009cfa76 alone: 13 passed, 1 skipped
Branch head 638dff2a (both commits): 15 passed, 1 skipped
Neighboring suites at branch head:
  qubes/tests/vm/mix/: 30 passed, 1 skipped
  qubes/tests/vm/qubesvm.py -k "ipv6 or qdb or net": 9 passed
  qubes/tests/api_admin.py -k "feature": 21 passed
```

The skipped test is `test_140_netvm`, which requires Dom0.

## Linters, typecheck, and patch replay

```text
python3 -m black -l80 --check --diff --extend-exclude artifacts/ qubes
134 files would be left unchanged.
python3 -m pylint qubes/vm/mix/net.py qubes/tests/vm/mix/net.py
10.00/10, 0 messages, 0 duplicated lines
python3 -m mypy --ignore-missing-imports --follow-imports=silent qubes/vm/mix/net.py
Success: no issues found in 1 source file
python3 -m mypy --ignore-missing-imports --exclude tests/ qubes
4 pre-existing errors (dispvm.py:803, ext/pci.py:46, dochelpers.py:77, tools/qubesd.py:33), also at base 8e45f31d, 0 in qubes/vm/mix/net.py
git am 0001-Fix-validation-of-net.fake-features.patch 0002-tests-validate-net.fake-feature-handlers.patch
applied cleanly on 8e45f31d198d5e70a991e77ab38395ea60424ada, trees 6e8ad5dc and a7d11ac7
```

## Not covered

- A live patched dom0 run, which timed out while applying the patch (exit 124). The BEFORE run above completed on the unmodified package.
- A release4.3 backport. The same dead handlers exist there (version 4.3.56).

## Files

<details><summary>Files in this proof folder</summary>

```text
0001-Fix-validation-of-net.fake-features.patch  the production fix commit
0002-tests-validate-net.fake-feature-handlers.patch  the test commit
live-qubes-4.3.2-before.log  the unmodified Qubes OS 4.3.2 dom0 BEFORE run, which timed out while applying the patch
review-r3-gemini-neon.md  the cross-family review record for the final commits
```

</details>

<details><summary>Models for each step</summary>

| Step | Model |
|---|---|
| Discovery | Gemini 4 Carbon |
| Triage | Gemini 4 Neon and Gemini 4 Carbon |
| Code rounds 1 to 3 | Claude Sonnet 5.6 |
| Code reviews rounds 1 to 3 | Gemini 4 Neon |
| Automated run on Qubes OS 4.3.2 dom0, not checked by hand | Claude Sonnet 5.6 |
| Prose | Claude Sonnet 5.6 |
| Prose review | Gemini 4 Neon |

Review record: `review-r3-gemini-neon.md`.

</details>

Written with AI assistance: patch and page by Claude Sonnet 5.6, review by Gemini 4 Neon, not checked by hand.
