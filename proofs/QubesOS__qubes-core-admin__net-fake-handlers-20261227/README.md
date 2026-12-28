# QubesOS/qubes-core-admin: net.fake-* address override validation never runs

An attacker controlling a management qube or a delegated Admin API caller with feature-set access can store a malformed override address, gateway, or netmask for a qube. The handlers that check these values listen for events qubesd never emits, so the Admin API stores them without validation. I reproduced this on unmodified Qubes OS 4.3.2 (qubes-core-dom0 4.3.51-1.fc41), where `qvm-features test-vm net.fake-ip '10.137.0.22}accept;#'` exits 0 and becomes the qube's `visible_ip`. The validation that QSB-066 added in 2021 (commit `d95b42df`) has not run since. The pull request is [QubesOS/qubes-core-admin#1070](https://github.com/QubesOS/qubes-core-admin/pull/1070) for [QubesOS/qubes-issues#11492](https://github.com/QubesOS/qubes-issues/issues/11492).

## Result

| Check on live Qubes OS 4.3.2 dom0 | Before | After |
|---|---|---|
| set `net.fake-ip` to `10.0.0.1; id` | exit 0, stored, `visible_ip` returned it | exit 1, `Invalid net.fake-ip value` |
| set `net.fake-gateway` to `not-an-ip` | exit 0, stored | exit 1, `Invalid net.fake-gateway value` |
| set `net.fake-netmask` to `99` and `25` | exit 0, stored | exit 1, `Invalid netmask value` |
| set valid `10.137.0.250`, `10.137.0.1`, `24`, `255.255.255.0`, an empty value, and delete with `-D` | not run | exit 0, `visible_ip` updated |

## Live Qubes OS 4.3.2 verification

On a live Qubes OS 4.3.2 dom0 (qubes-core-dom0 4.3.51-1.fc41), I tested the `untrusted` qube through the live qubesd. Before the fix, all four invalid values were accepted and `visible_ip` exposed the stored string. After applying the hunk from 009cfa76 to the installed network mixin and restarting qubesd, all four failed with exit code 1 and the stored value stayed unchanged. A valid address, gateway, CIDR netmask, and dotted netmask, an empty value, and `-D` deletion all succeeded and updated `visible_ip`.

The hunk was applied directly to the installed 4.3.51 code. The RPM was not rebuilt, and the branch was not booted live. The pristine file `9ab6c00948a2b180744fc4ab1ffae5fad526e03e3db43537d11aaec3168374e5` was restored afterwards, and qubesd was active with the qube clean.

<details><summary>Live Qubes OS 4.3.2 dom0 before/after trace (decisive lines)</summary>

From `live-qubes-4.3.2.log`:

```text
RPM: qubes-core-dom0-4.3.51-1.fc41.noarch
PRISTINE_SHA: 9ab6c00948a2b180744fc4ab1ffae5fad526e03e3db43537d11aaec3168374e5
=== BEFORE (stock qubes-core-dom0-4.3.51-1.fc41) ===
  [bad_fake_ip] rc=0 | <accepted>
  [bad_fake_gw] rc=0 | <accepted>
  [bad_fake_nm_99] rc=0 | <accepted>
  [bad_fake_nm_25] rc=0 | <accepted>
  stored net.fake-ip='10.0.0.1; id' | visible_ip='10.0.0.1; id'
=== AFTER (Commit 1 hunk applied to live qubesd qubes/vm/mix/net.py) ===
  [bad_fake_ip] rc=1 | qvm-features: error: Invalid net.fake-ip value: '10.0.0.1; id'
  [bad_fake_gw] rc=1 | qvm-features: error: Invalid net.fake-gateway value: 'not-an-ip'
  [bad_fake_nm_99] rc=1 | qvm-features: error: Invalid netmask value
  [bad_fake_nm_25] rc=1 | qvm-features: error: Invalid netmask value
  [ok_fake_ip] rc=0 | <accepted>
  [ok_fake_gw] rc=0 | <accepted>
  [ok_fake_nm_cidr] rc=0 | <accepted>
  [ok_fake_nm_dotted] rc=0 | <accepted>
  visible_ip_after_valid_set='10.137.0.250'
  [ok_clear_empty] rc=0 | <accepted>
  [ok_del_fake_ip] rc=0 | <accepted> | visible_ip_after_del=''
=== RESTORE ===
RESTORED_PRISTINE_SHA: 9ab6c00948a2b180744fc4ab1ffae5fad526e03e3db43537d11aaec3168374e5
QUBESD_STATUS: active
UNTRUSTED_FAKE_FEATURES: CLEAN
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

- Rebuilding and installing the RPM from the branch, and booting `origin/main` with the fix. The live run applied the hunk to the installed 4.3.51 package.
- A release4.3 backport. The same dead handlers exist there (version 4.3.56).

## Files

<details><summary>Files in this proof folder</summary>

```text
0001-Fix-validation-of-net.fake-features.patch  the production fix commit
0002-tests-validate-net.fake-feature-handlers.patch  the test commit
live-qubes-4.3.2.log  the live Qubes OS 4.3.2 dom0 before/after run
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

Written with AI assistance: patch, page, and live dom0 run by Claude Sonnet 5.6, review by Gemini 4 Neon, not checked by hand.
