# Defensive patches for four network and GUI bugs

This folder holds patches for four bugs in the Qubes OS network and GUI code, with a test for each. Every test fails on the current upstream code and passes with the patch. Nothing here has been sent to the upstream projects.

None of the bugs lets an untrusted qube break out of its qube. They are reliability and hardening bugs. The table says who has to do what to hit each one.

## What each patch does

| # | Component | What went wrong | Who hits it | Files |
|---|---|---|---|---|
| 1a | `mirage-nat` at `d73729355c32` | `remove_connections` deleted the entries a client opened towards the outside, but not the paired reply entries. A host that the client had already contacted could keep sending TCP, UDP and ICMP to it after the firewall rules were tightened. | A user of the Mirage firewall, an optional community firewall qube | `01a`, `01c` |
| 1b | `qubes-mirage-firewall` at `6188bf46460b` | The firewall read the numbered rules from QubesDB and stopped at the first missing number. If `0000` was missing, it saw no rules and denied everything. If a middle rule was missing, it ignored the rules after it. | A user of the Mirage firewall with a rule that is not for IPv4, such as one with `dst6` | `01b` |
| 2 | `qubes-core-admin` at `8e45f31d198d` | `/connected-ips` is the list that `qubes-firewall` uses for its anti-spoofing rules. For a qube with `net.fake-ip`, the list held the fake address. The net qube sees the real address, so the real address was not protected and the fake address was blocked for every other qube. | A user who sets `net.fake-ip` on a qube | `02a`, `02b` |
| 3 | `qubes-core-agent-linux` at `b7b82087aaf3` | A `dsthost` rule is turned into nft rules once for the IPv4 address of a qube and once for its IPv6 address. A name with only an A record, or only an AAAA record, made the lookup for the other family fail. The whole rule set of that address was then replaced by a drop of everything. | Any qube with a `dsthost` rule for a name that has one address family only | `03a`, `03b` |
| 4 | `qubes-gui-agent-linux` at `da90c4ff73e9` | `icon-sender` sent a frame shorter than its header when `_NET_WM_ICON` was cut off. The receiver in dom0 or the GUI qube then took the next frame for pixels. Separately, the mask loops of old X icons used the wrong row length. | Any qube with a program that sets a cut off icon or a mask of an odd size | `04a`, `04b` |

### Patch 1a: the reply entries

The reply entry of a mapping keeps the client address in the second address of its value. The cleanup only looked at the first one. It now looks at both. The new test adds a UDP, a TCP and an ICMP mapping for a client, removes the connections of that client and expects the request and the reply to be untranslated. `01c` is that test, as a separate commit.

One side effect: a mapping that redirects traffic to the removed client address is dropped too. The port of such a mapping is not reported as freed, which is the same as for the reply entries.

### Patch 1b: gaps in the rule numbers

`qubesd` numbers the rules before it drops the ones it does not send for IPv4, so the numbers can have gaps. `Dao.read_rules` now reads every four digit key under the client address in key order, and skips keys such as `policy`. The rule number is only used in log lines. A rule that does not parse still gives one deny-all rule, as before.

The diff has 48 changed lines because the old recursive function and the new one have different shapes. The logic is the same as before, with the lookup by key replaced by a walk over the keys.

The test is `test_dao_rule_gap.ml` with `run_test_dao_rule_gap.sh`. It builds the real `dao.ml` of the tree against a small stand-in for `mirage-qubes`, because that library only builds on Xen.

### Patch 2: the real address

The net qube rewrites the address of a qube that has `net.fake-ip`, so it sees the real address of that qube. The list is now built from the real address. Without a fake address it is the same value as before. The IPv6 line is unchanged, because `visible_ip6` is already `ip6`.

No open pull request of ours changes these lines. `qubes-core-admin#1070` makes a change of `net.fake-ip` reload the list. For the IPv4 list that reload is no longer needed with this patch, but it does no harm.

### Patch 3: names with one address family

When the lookup for one family says that the name has no address there, the code looks the name up in the other family. glibc says so with `EAI_NODATA` for an empty answer. For a `CNAME` to a target with one family only, as `yum.qubes-os.org` is, glibc says `EAI_NONAME` instead. musl says `EAI_NONAME` for every such name, and POSIX defines `EAI_ADDRFAMILY`. The code accepts all three. If that works, the name exists, so the lookup returns no addresses, and the rule is left out of the nft rules for this family. It can match nothing there, and the remaining rules still apply. A name that does not resolve in either family is still an error, so a typo or a broken resolver still gives a drop of everything. Timeouts and server failures (`EAI_AGAIN`, `EAI_FAIL`) are not on the list, so a failed lookup never skips a rule. The DNS information written to QubesDB has an empty set for such a name.

### Patch 4: the icon sender

Two commits. `04a` stops at the first `_NET_WM_ICON` entry that does not fit in the property. It also skips entries with a zero width or height. A single odd word at the end no longer raises an error. `04b` uses the width of the mask as the row length in the 1-bit and the 8-bit mask loops. It ignores a mask whose size differs from the pixmap. The 8-bit loop used a pixel variable that was never set.

The test is `test_icon_sender.py`. It replaces the X connection with small stand-ins and reads the output the way `icon-receiver` does: the window id, the size, then width times height pixels.

## Test results

Each test runs against the original code and against the patched code.

| # | Test | Before | After |
|---|---|---|---|
| 1a | `lib_test` of `mirage-nat` | 3 of 28 failed | 28 passed |
| 1b | `test_dao_rule_gap.ml` | 2 of 6 checks failed | all 6 passed |
| 2 | `test_190_connected_ips_use_real_ip` in `qubes/tests/vm/mix/net.py` | 1 failed, 13 passed | 14 passed |
| 3 | `qubesagent.test_firewall` | 4 errors in 35 tests | 35 passed |
| 4 | `test_icon_sender.py` | 5 failures and 3 errors in 10 tests | 10 passed |

The decisive lines, all from `verification.log`:

```
$ mirage-nat tests on the original code
FAIL the reply is gone
3 failures! in 0.066s. 28 tests run.

$ test_dao_rule_gap.ml on the original dao.ml
[FAIL] gap at 0000: rule 1 is kept, not replaced by deny-all
[FAIL] gap at 0001: rules 0 and 2 are read in order

$ qubes-core-admin test on the original code
E       AssertionError: '10.137.0.1' not found in ['10.137.0.4', '192.168.1.128']

$ qubes-core-agent-linux tests on the original code
qubesagent.firewall.RuleParseError: Failed to resolve v6only.example: [Errno -5] No address associated with hostname
qubesagent.firewall.RuleParseError: Failed to resolve cname.example: [Errno -2] No address associated with hostname

$ test_icon_sender.py on the original icon-sender
AssertionError: frame for 64x64 has 8 of 16384 pixel bytes: the receiver would read into the next frame
```

After the patches the same commands pass. The `qubes-core-admin` run also covers the qube, firewall and network mixin tests with the patch applied, and they pass.

`verify.sh` repeats all of this on fresh clones. It also checks that the tree after the patches equals the one in `trees.json`.

### What was not tested

- Nothing was run on a Qubes OS system. There was no Mirage firewall unikernel, no `net.fake-ip` qube, no `nft` ruleset and no X session.
- Patch 1a was tested with the `mirage-nat` library alone. Patch 1b was tested on `dao.ml` alone. The unikernel was not built, and `ocamlformat` was not run because its pinned version does not install on the compiler of the build image.
- Patch 2 was tested with the unit test fixtures. No integration test ran.
- Patch 3 was tested with a fake `getaddrinfo()`. The error numbers for a name with one address family come from the glibc and musl behaviour that the reviewer found. The musl case did not run on a real Alpine template.
- Patch 4 was tested without `xcffib` and without an X server. The icon data comes from stand-ins.
- The commits are not signed.
- The review by a model of another family (named below) covered the code, the tests and the checks, not a Qubes OS system. It found the `EAI_NONAME` case in patch 3, which is now handled and tested. The four other patch sets passed it without a change.

## Files

| File | Content |
|---|---|
| `01a-*`, `01b-*`, `02a-*`, `03a-*`, `04a-*`, `04b-*` | The fixes, as `git format-patch` output |
| `01c-*`, `02b-*`, `03b-*` | The tests that live in the repositories, each as its own commit |
| `test_dao_rule_gap.ml`, `run_test_dao_rule_gap.sh` | Test for patch 1b |
| `test_icon_sender.py` | Test for patch 4 |
| `verify.sh` | Clones the sources, applies the patches and runs every check |
| `trees.json` | Base commit and tree, and the commit and tree of every patch |
| `verification.log` | Output of `verify.sh` |
| `style-check-r2.log` | Output of the commit message, shape and page checks |

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Reading the findings, writing the patches and tests, running the checks, writing this page | Claude Sonnet 5.5 |
| Review by a model of another family, with a live `getaddrinfo()` check that found the `EAI_NONAME` case | Gemini 4 Carbon (`ai-gateway/gemini/gemini-4-carbon`) |
| Fix of that finding and the new checks | Claude Sonnet 5.5 |

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote the patches, the tests and this page, and ran every check listed above on a build host. Gemini 4 Carbon reviewed them. No Qubes OS system and no human review was involved.
