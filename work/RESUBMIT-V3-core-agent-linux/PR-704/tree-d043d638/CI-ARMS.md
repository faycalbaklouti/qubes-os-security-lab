# CI results for the #704 series (Fedora 44 image: ./run-tests, then CI's shellcheck line)

Commits: 6c057e91 (track the ICMP type), c4df40b5 (fix), 107e4926 (tests). Arms: main plus only the new tests (1a9d317c); the final branch with the fix commit reverted (577ad45f).

## main-573c5c05

```
## 2026-12-16T01:04:08Z label=main-573c5c05 commit=573c5c057134b6966c2d507e671d7f55dfbd5e1b tree=12e3240520b1fea4faf4656e5699e5781718932c image=localhost/rccal-ci-f44b
## ./run-tests
Ran 35 tests in 0.269s
OK
run-tests exit: 0
## shellcheck -e SC1117 $(grep -l ^#!/bin/\(ba\)\?sh $(git ls-files))
shellcheck exit: 0; files checked: 113
```

## pr704-c1-6c057e91

```
## 2026-12-16T01:16:58Z label=pr704-c1-6c057e91 commit=6c057e91caf994a90992e0290557a7eedd5202fb tree=a888ebb2390d3d1de673aa2cb88987e53112a604 image=localhost/rccal-ci-f44b
## ./run-tests
Ran 35 tests in 0.218s
OK
run-tests exit: 0
## shellcheck -e SC1117 $(grep -l ^#!/bin/\(ba\)\?sh $(git ls-files))
shellcheck exit: 0; files checked: 113
```

## pr704-c2-c4df40b5

```
## 2026-12-16T01:16:58Z label=pr704-c2-c4df40b5 commit=c4df40b5c23a16c7f9f3c8c6a59ec9f84282a3ff tree=510e326d56d4af51561e3079a71a562652152630 image=localhost/rccal-ci-f44b
## ./run-tests
Ran 35 tests in 0.169s
OK
run-tests exit: 0
## shellcheck -e SC1117 $(grep -l ^#!/bin/\(ba\)\?sh $(git ls-files))
shellcheck exit: 0; files checked: 113
```

## pr704-c3-107e4926

```
## 2026-12-16T01:16:58Z label=pr704-c3-107e4926 commit=107e492645c33a2c6004879b284db061203cd50c tree=d043d638f57ea4a906011df39d0ece921630d469 image=localhost/rccal-ci-f44b
## ./run-tests
Ran 38 tests in 0.255s
OK
run-tests exit: 0
## shellcheck -e SC1117 $(grep -l ^#!/bin/\(ba\)\?sh $(git ls-files))
shellcheck exit: 0; files checked: 113
```

## pr704-arm-base-tests-1a9d317c

```
## 2026-12-16T01:16:58Z label=pr704-arm-base-tests-1a9d317c commit=1a9d317c5569c99c7bbe2b2b131238f611f67cf6 tree=fa4d51d0e63f921d4fb7b690ee5a017b4c6ec710 image=localhost/rccal-ci-f44b
## ./run-tests
FAIL: test_011_apply_rules_drop_port_range (qubesagent.test_firewall.TestNftablesWorker.test_011_apply_rules_drop_port_range)
AssertionError: Element counts were not equal:
FAIL: test_012_apply_rules_drop_portless (qubesagent.test_firewall.TestNftablesWorker.test_012_apply_rules_drop_portless)
AssertionError: Element counts were not equal:
FAIL: test_013_apply_rules_drop_icmpv6 (qubesagent.test_firewall.TestNftablesWorker.test_013_apply_rules_drop_icmpv6)
AssertionError: Lists differ: [] != [['conntrack', '-D', '--src', '<public-ip>', '[59 chars]28']]
Ran 38 tests in 0.403s
FAILED (failures=3)
run-tests exit: 1
## shellcheck -e SC1117 $(grep -l ^#!/bin/\(ba\)\?sh $(git ls-files))
shellcheck exit: 0; files checked: 113
```

## pr704-arm-fix-reverted-577ad45f

```
## 2026-12-16T01:17:04Z label=pr704-arm-fix-reverted-577ad45f commit=577ad45f6b07c69b81c109f26dcd4244e418ed0a tree=c8425606ded094ed80bf900f372c989ff2985263 image=localhost/rccal-ci-f44b
## ./run-tests
FAIL: test_011_apply_rules_drop_port_range (qubesagent.test_firewall.TestNftablesWorker.test_011_apply_rules_drop_port_range)
AssertionError: Element counts were not equal:
FAIL: test_012_apply_rules_drop_portless (qubesagent.test_firewall.TestNftablesWorker.test_012_apply_rules_drop_portless)
AssertionError: Element counts were not equal:
FAIL: test_013_apply_rules_drop_icmpv6 (qubesagent.test_firewall.TestNftablesWorker.test_013_apply_rules_drop_icmpv6)
AssertionError: Lists differ: [] != [['conntrack', '-D', '--src', '<public-ip>', '[59 chars]28']]
Ran 38 tests in 0.173s
FAILED (failures=3)
run-tests exit: 1
## shellcheck -e SC1117 $(grep -l ^#!/bin/\(ba\)\?sh $(git ls-files))
shellcheck exit: 0; files checked: 113
```

