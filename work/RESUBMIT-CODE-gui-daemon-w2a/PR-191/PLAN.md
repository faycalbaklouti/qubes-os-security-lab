# Plan: QubesOS/qubes-gui-daemon#191 under the 14 Dec rules (author: Claude Opus 5.5)

## Problem

`qubes-guid -p NAME=c:v1,v2,...` stores 8-byte `long` values in a buffer of 4 bytes per value, so a long list corrupts the heap and aborts `qubes-guid` at start-up; an empty item (`c:1,,2`) aborts through an `assert()`. No Qubes tool passes a `c:` property: the only `-p` caller, `qvm-start-daemon` on KDE, passes a string (`s:`), so only a dom0 user starting `qubes-guid` by hand can hit it.

## Current PR head (c61820de, 22+/24-)

Rewrites the `c:` parser: `strsep()` with `reallocarray()` per value, `isspace()` trimming, rejection of empty, negative, non-numeric and above-`UINT32_MAX` values with `errx()`, a new `#include <ctype.h>`.

## Options

A. Keep the head (new commit without the trailer). More than the bug needs: input validation for a dom0 operator's own argument.

B. One line: `value_c = malloc(nelements * sizeof(*value_c));`. Fixes the overflow; the `a:` branch beside it already allocates with `sizeof(Atom)`. Empty items still end `qubes-guid` through the `assert()`, as on `main`, which is a refusal of a malformed dom0 argument. Needs a re-proof (dom0 package swap, `qubes-guid` with 1000 values: `main` aborts, B sets the property).

C. B plus a clean error for empty items instead of the `assert()` (2 to 4 more lines). Matches the issue's "Expected" text, but it is error-message polish for the same dom0-only input.

D. Withdraw: close the PR with one short comment that says the one-line fix in words; push nothing. QubesOS/qubes-issues#11330 stays open with its analysis.

## Choice and evidence

D. The rules adopted on 14 Dec ask first whether the change should exist (qubes-code-quality C0): C0.2 keeps a non-security bug found by code analysis in the tracker (marmarek, qubes-devel msg06016: "Please priority existing issues (things users reported as practical problems) over issues you (or your agent) find by code analysis"); C0.4 sends only bugs with user impact, and marmarek, closing our qubes-vmm-xen#230 on 11 Dec: "please do not open minor pull request, as you are basically doing denial of service on our review" (https://github.com/QubesOS/qubes-vmm-xen/pull/230). Nothing in Qubes reaches this code with a `c:` value, and dom0 acting on its own command line is outside the threat model. The user stopped non-security submissions on 14 Dec; a withdrawal is not one.

Counterpoint I weighed: ben prefers "a PR for every issue opened"; B would cost a maintainer seconds. But it still costs a CI and openQA run and a review slot for a defect no user can reach, and the open issue already tells a maintainer the fix. If the critics show with evidence that the maintainers would rather merge B, B is the fallback (one line, one commit, re-proof as above).

## What the judge does for D

Re-read the PR and the issue (no change since 4 Dec expected), close the PR with one comment of one or two sentences written by the prose step from FACTS.md, leave the issue open, push nothing.
