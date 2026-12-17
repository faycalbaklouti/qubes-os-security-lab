# CI results for the rewritten #704 series (Fedora 44 image: ./run-tests, then CI's shellcheck line)

Commits: 34ca3d37 (track the ICMP type), 2e5c5bd1 (fix), e45d1016 (tests), final tree 3e2c1a389d96caff1d85c3e9a883ef02bf49e08b. Arms: main plus only the new tests (c5dcd256, the same tree fa4d51d0 as the earlier arm 1a9d317c, because the tests didn't change); the final branch with the fix commit reverted (5ad76527). main-573c5c05 is the run of 01:04Z, unchanged.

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

## pr704-c1-34ca3d37

```
## 2026-12-16T06:23:31Z label=pr704-c1-34ca3d37 commit=34ca3d376f957327478639cc4ca10760cd229060 tree=f5fa520e3c6d16380dbb9a571b4d2e0f9644fa92 image=localhost/rccal-ci-f44b
## ./run-tests
Ran 35 tests in 0.523s
OK
run-tests exit: 0
## shellcheck -e SC1117 $(grep -l ^#!/bin/\(ba\)\?sh $(git ls-files))
shellcheck exit: 0; files checked: 113
```

## pr704-c2-2e5c5bd1

```
## 2026-12-16T06:23:37Z label=pr704-c2-2e5c5bd1 commit=2e5c5bd15dad0d233e58f39d249d389dad04e1a4 tree=f9025fbda7489e8307429fe941fd84ffbb680301 image=localhost/rccal-ci-f44b
## ./run-tests
Ran 35 tests in 0.446s
OK
run-tests exit: 0
## shellcheck -e SC1117 $(grep -l ^#!/bin/\(ba\)\?sh $(git ls-files))
shellcheck exit: 0; files checked: 113
```

## pr704-c3-e45d1016

```
## 2026-12-16T06:23:43Z label=pr704-c3-e45d1016 commit=e45d10169c144acaab8392bdf530851ee0ded0f5 tree=3e2c1a389d96caff1d85c3e9a883ef02bf49e08b image=localhost/rccal-ci-f44b
## ./run-tests
Ran 38 tests in 0.316s
OK
run-tests exit: 0
## shellcheck -e SC1117 $(grep -l ^#!/bin/\(ba\)\?sh $(git ls-files))
shellcheck exit: 0; files checked: 113
```

## pr704-arm-base-tests-c5dcd256

```
## 2026-12-16T06:24:05Z label=pr704-arm-base-tests-c5dcd256 commit=c5dcd2563d665c4c7d2d4ff69e1a52246b7e1d08 tree=fa4d51d0e63f921d4fb7b690ee5a017b4c6ec710 image=localhost/rccal-ci-f44b
## ./run-tests
FAIL: test_011_apply_rules_drop_port_range (qubesagent.test_firewall.TestNftablesWorker.test_011_apply_rules_drop_port_range)
AssertionError: Element counts were not equal:
FAIL: test_012_apply_rules_drop_portless (qubesagent.test_firewall.TestNftablesWorker.test_012_apply_rules_drop_portless)
AssertionError: Element counts were not equal:
FAIL: test_013_apply_rules_drop_icmpv6 (qubesagent.test_firewall.TestNftablesWorker.test_013_apply_rules_drop_icmpv6)
AssertionError: Lists differ: [] != [['conntrack', '-D', '--src', '<public-ip>', '[59 chars]28']]
Ran 38 tests in 0.276s
FAILED (failures=3)
run-tests exit: 1
## shellcheck -e SC1117 $(grep -l ^#!/bin/\(ba\)\?sh $(git ls-files))
shellcheck exit: 0; files checked: 113
```

## pr704-arm-fix-reverted-5ad76527

```
## 2026-12-16T06:24:11Z label=pr704-arm-fix-reverted-5ad76527 commit=5ad76527fdba64ae81dbbb63e2fcaafdde2bb1f4 tree=82825e1020afbd0c80d7b905f17f9840de0958b8 image=localhost/rccal-ci-f44b
## ./run-tests
FAIL: test_011_apply_rules_drop_port_range (qubesagent.test_firewall.TestNftablesWorker.test_011_apply_rules_drop_port_range)
AssertionError: Element counts were not equal:
FAIL: test_012_apply_rules_drop_portless (qubesagent.test_firewall.TestNftablesWorker.test_012_apply_rules_drop_portless)
AssertionError: Element counts were not equal:
FAIL: test_013_apply_rules_drop_icmpv6 (qubesagent.test_firewall.TestNftablesWorker.test_013_apply_rules_drop_icmpv6)
AssertionError: Lists differ: [] != [['conntrack', '-D', '--src', '<public-ip>', '[59 chars]28']]
Ran 38 tests in 0.250s
FAILED (failures=3)
run-tests exit: 1
## shellcheck -e SC1117 $(grep -l ^#!/bin/\(ba\)\?sh $(git ls-files))
shellcheck exit: 0; files checked: 113
```
