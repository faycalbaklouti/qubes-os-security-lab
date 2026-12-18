# qubes-issues#11384: devices widget markup, unit tests in a container

The devices widget in dom0 interprets device names from a qube as Pango markup ([QubesOS/qubes-issues#11384](https://github.com/QubesOS/qubes-issues/issues/11384)). An ampersand in a name leaves the row empty, and tags change the text's appearance. These GTK unit tests ran in a container. The bare-metal dom0 run with full-screen screenshots is section 1 of the run report in [trace 66](../../traces/66-baremetal-open-prs-live-verify-2026-12-12.txt).

As of 18 December 2026 the issue and its fix, [QubesOS/qubes-desktop-linux-manager#366](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366), are open. #366 now also escapes device descriptions in notifications. Its later records cover the [live menu run](../QubesOS__qubes-desktop-linux-manager__366-r2/README.md), the [CI jobs](../QubesOS__qubes-desktop-linux-manager__366-r3/README.md) and the [notifications](../QubesOS__qubes-desktop-linux-manager__366-r4/README.md).

## Result

| Run | Result |
|---|---|
| the two new tests, before the fix | 2 failed |
| the two new tests, with the fix | 2 passed |
| the widget's own tests, with the fix (v2 in the log) | 19 passed |

Before the fix, the label holds the name as markup instead of the escaped text:

```text
E         - &lt;span foreground=&quot;red&quot;&gt;Trusted keyboard&lt;/span&gt;
E         + <span foreground="red">Trusted keyboard</span>
```

## Files

The files retain the test run's original contents and scratch paths. Only lab host names, addresses and instance IDs would have been replaced.

- [`device-markup-prefix.log`](device-markup-prefix.log), 2586 bytes: the two new tests before the fix
- [`device-markup-postfix.log`](device-markup-postfix.log), 98 bytes: the same tests with the fix
- [`qdlm-tests-qdlm-v2.log`](qdlm-tests-qdlm-v2.log), 553 bytes: the widget's own tests with the fix

Written with AI assistance: AI agents ran these tests, Claude Opus 5.5 rewrote this page on 18 December 2026 and GPT 6.3 Astra reviewed the rewrite, with nothing checked by hand.
