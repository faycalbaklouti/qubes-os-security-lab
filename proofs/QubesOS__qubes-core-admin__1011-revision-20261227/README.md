# Refuse to start a qube whose IP address is in use

This is the proof page for the revision of QubesOS/qubes-core-admin#1011.

Two qubes behind the same net qube can run with the same IP address. The net qube keys firewall rules by IP address in QubesDB, so starting a second qube with the same IP (for example, a clone that kept a manually set IP) replaces the running qube's firewall rules. With this change, the second qube fails to start instead.

## Commits

| Commit | Content | File | Lines |
|---|---|---|---|
| `923082c07ede` | Fix | `qubes/vm/mix/net.py` | +27/-0 |
| `50b3bd5b39f3` | Test | `qubes/tests/vm/mix/net.py` | +34/-0 |

The base is `8e45f31d198d` and the tree is `04b099b06fd53eb3d9a6e5cba2d4160695992b0d`. Both commits are signed with key `C639016166787AC6`.

## Live test

The test ran on Qubes OS 4.3.2 with `qubes-core-dom0-4.3.51-1.fc41.noarch` and `qubes-core-admin-client-4.3.35-1.fc41.noarch`.

| Case | Stock 4.3.51 | With the change |
|---|---|---|
| Shared IPv4, peer running | starts, rc=0 | refused, rc=1 |
| Shared IPv6, peer running | not run | refused, rc=1 |
| Shared IPv4, peer halted | starts, rc=0 | starts, rc=0 |
| Distinct IPv4 and IPv6 | not run | starts, rc=0 |

`main` wasn't run live on 4.3.2, and the RPM wasn't rebuilt. With the change, the IPv4 and IPv6 lookup commands (qvm-ls --no-spinner --prefs ip=10.137.0.211 and ip6=fd09:24ef:4179::a89:13) each listed t1011-a and t1011-b. Negative controls for unused addresses (10.137.0.212 and fd09:24ef:4179::fffe) returned empty output.

## Unit test

On `main` (8e45f31d198d):

```
$ pytest qubes/tests/vm/mix/net.py -k test_190_start_with_ip_in_use
E               AssertionError: QubesVMError not raised
FAILED qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_190_start_with_ip_in_use
1 failed, 1 warning in 0.42s
```

`qubes/tests/vm/mix/net.py` and `qubes/tests/vm/qubesvm.py`:

| Tree | Passed | Skipped |
|---|---|---|
| `main` (`8e45f31d198d`) | 117 | 8 |
| Fix commit (`923082c07ede`) | 117 | 8 |
| Branch tip (`50b3bd5b39f3`) | 118 | 8 |

`black -l80 --check` and `pylint` passed with 0 errors, and `mypy` output matched `main` identically with the same 3 pre-existing errors outside the touched files.

The test passes on the branch tip, `50b3bd5b39f3`.

## Files

- [Fix patch](0001-Refuse-to-start-a-qube-with-an-IP-in-use-on-its-netv.patch)
- [Test patch](0002-tests-check-starting-a-qube-with-an-IP-in-use.patch)
- [Live test log](live-qubes-4.3.2.log)
- [Code review](code-review.md)

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Plan critique | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`) |
| Initial methods and draft commit messages | Claude Sonnet 5.6 (`anthropic/claude-sonnet-5-6`) |
| Corrected methods and final commit messages | Claude Sonnet 5.5 (`anthropic/claude-sonnet-5-5`) |
| Local preparation, unit, lint and type checks, proof collection | GPT 6.3 Astra (`openai/gpt-6.3-astra`) |
| Independent code review (SHIP, 0 blocking points) | Gemini 4 Carbon (`ai-gateway/gemini/gemini-4-carbon`) |
| Live Qubes OS 4.3.2 verification | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`) |
| PR body, reply and proof README | Claude Sonnet 5.6 (`anthropic/claude-sonnet-5-6`) |
| Prose review, rounds 1 and 2 | Gemini 4 Carbon (`ai-gateway/gemini/gemini-4-carbon`) |

</details>

Written with AI assistance: Claude Sonnet 5.6 and 5.5 wrote the code and text, GPT 6.3 Astra ran unit checks, Gemini 4 Neon reviewed the plan and ran live Qubes tests, and Gemini 4 Carbon reviewed code and text, with no check by hand.
