# Facts for the description of BawdyAnarchist/quBSD#14

One commit on `ff1a077`, `c_code/xephyr-xclip.c`, 2 insertions and 2 deletions (the diff is attached). Each fact ends with where it belongs: V visible, T inside the bold "Testing and verification" fold, F in a plain fold below it, X leave out. The repository has no merged pull request with a description: its only merged PR, #11, has an empty body, and the maintainer commits straight to `main` with one-line messages. The examples are therefore the maintainer's own commit messages and two of their issue comments.

Title: `Reset Ctrl/Shift state on key release in xephyr-xclip [sec:low]` (the commit subject plus the tag).

Shape of the text, in this order:
1. Paragraph 1, the security grounds G1 to G4. Name the attacker as "a malicious program".
2. Paragraph 2, the cause and the change (C1, C2).
3. The bold "Testing and verification" fold: T1 to T5, exactly five sentences.
4. One plain fold with the decisive lines below.
5. The last line of the text, after both folds: `Related to #13`.

Links (all at `main` `19a380f`, which has the same `c_code/` files as `ff1a077`):
- release branch with the bug: https://github.com/BawdyAnarchist/quBSD/blob/19a380f020bbe4329ff0e1ee1841b5d696db2156/c_code/xephyr-xclip.c#L769-L773
- the 50 ms paste window (`#define PASTE_XI_MS 50`): https://github.com/BawdyAnarchist/quBSD/blob/19a380f020bbe4329ff0e1ee1841b5d696db2156/c_code/xephyr-xclip.c#L71
- the copy lease: `#define COPY_LEASE_MS 20` at https://github.com/BawdyAnarchist/quBSD/blob/19a380f020bbe4329ff0e1ee1841b5d696db2156/c_code/xephyr-xclip.c#L70, multiplied by 1000 in the lease check at https://github.com/BawdyAnarchist/quBSD/blob/19a380f020bbe4329ff0e1ee1841b5d696db2156/c_code/xephyr-xclip.c#L169, so 20 seconds
- the spec's isolation promise: https://github.com/BawdyAnarchist/quBSD/blob/19a380f020bbe4329ff0e1ee1841b5d696db2156/c_code/xephyr-xclip-spec.md?plain=1#L123
- proof page (commands, logs, environment): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6a2a079081ef079de218e89360f808d807e937a5/proofs/BawdyAnarchist__quBSD__14-rebase-ff1a077/README.md
- history of the broker file on `main` (last change 1 Aug 2025): https://github.com/BawdyAnarchist/quBSD/commits/19a380f020bbe4329ff0e1ee1841b5d696db2156/c_code/xephyr-xclip.c

## Security grounds (first lines, before any code name)

The first paragraph carries all four grounds: the attacker and what they control (G1), the boundary (G2), the precondition (G3, one sentence) and what was shown (G4, one short clause). The cause and the change come after it.

- G1 Attacker: a malicious program in a quBSD jail, whose GUI runs in its own Xephyr display, while that display's window has the focus. It is an X client of its own display and can ask that display for CLIPBOARD at any time. [V]
- G2 Effect across the boundary: it can read text the user copied in another jail's display, without the user pasting. The broker exists to prevent exactly that; its spec says the host-keyboard check "prevents a malicious (but focused) jail from stealing clipboard data without a legitimate, user-initiated paste action" (spec link). [V]
- G3 Precondition: the user runs the optional `xephyr-xclip` broker, which is built by hand from `c_code/` and started from xinitrc, as its file header says; nothing else in the repository builds or starts it. Ctrl has been pressed at least once since the broker started, and any Ctrl+C counts, because the broker reads every key from the host display. The copy is less than 20 seconds old (lease links). Then the user types a plain `v` into the jail's window, and the request arrives within 50 ms of that key (paste-window link). Shift followed by `Insert` is the same mistake. [V, one or two sentences]
- G4 What was shown: with the real broker, a second Xephyr display read text copied in the first after a Ctrl tap and a plain `v`; Shift then `Insert` did the same. [V as one short clause, said as an observation with a plain verb, for example "I reproduced this with the real broker: ..."; the result with the fix, the counts and the release go in T] The test clients were `xclip` processes talking to the two displays, not programs inside jails; the jail boundary comes from the design (each jail gets its own display). [T, in the untested sentence]
- G5 Inference, not shown: a focused client receives the keys typed into its window, so it can time its request to the `v`. The test sent the request right after the key by script. [V only with "can", or X]

Suggested opening (the critic's wording, the writer decides): "A program in the focused Xephyr display can read text copied in another display without the user pasting it."

## Cause and change

- C1 The broker follows Ctrl and Shift through the host display's raw XI2 key events. The release branch sets the two flags to 1, the same as the press branch, so after the first press they never clear. The broker then treats Ctrl as held, so a plain `v` counts as Ctrl+V. The same mistake affects Shift+Insert. [V]
- C2 The change, as behaviour: the release branch now sets both flags to 0, so each clears when its key goes up. Say what the code now does; don't make the change or the PR the subject ("This change ..."). [V, can join C1]
- C3 Nothing else changes: Ctrl+V, Shift+Insert and middle-click paste, copy detection, the clipboard following focus, and the lease are untouched. [X, or one clause]
- C4 The broker's first version cleared the flags on release (`605900a`); the 1s came with `7f33a8b` (1 Aug 2025). [X unless a maintainer asks]

## Testing and verification

The bold fold has exactly these five facts, one plain sentence each:

- T1 Where: FreeBSD 14.5 in a VM, with Xvfb as the host display, two Xephyr displays driven by `xdotool` and `xclip`, on `ff1a077`; `main` hasn't changed the broker since (file history link). [T]
- T2 Before and after: on `ff1a077`, Ctrl then a plain `v`, and Shift then `Insert`, were served in 3 of 3 runs; with the fix, both were denied in 3 of 3. [T]
- T3 Normal use: Ctrl+V and Shift+Insert were served on both builds, and a plain `v` with no Ctrl press was denied on both. [T]
- T4 Not tested: programs inside jails under a real Xorg session (the clients were `xclip` on the host), quBSD's installer, middle-click paste and lease expiry. [T]
- T5 Proof link: the proof page has the scripts, both full logs and the environment. [T]

Left for the proof page (X here): the window manager, the build command and compiler version (`cc -DDEBUG -Wall -Wextra -Werror -std=c11`, FreeBSD clang 21.1.8, no warnings), and the steps of each try.

Decisive lines for the plain folds (verbatim from the first of the 3 runs in each log; the other runs are the same):

Before, `ff1a077` (`clip-main.log`):

```
$ sh clip-test.sh main
[main] Ctrl+V (normal paste)              : PASTE_SERVED
[main] Shift+Insert (normal paste)        : PASTE_SERVED
[main] Ctrl pressed+released, then plain v: PASTE_SERVED
[main] Shift pressed+released, then Insert: PASTE_SERVED
```

After, with the fix (`clip-fix.log`):

```
$ sh clip-test.sh fix
[fix] Ctrl+V (normal paste)              : PASTE_SERVED
[fix] Shift+Insert (normal paste)        : PASTE_SERVED
[fix] Ctrl pressed+released, then plain v: denied (xclip: Error: window id 0x200001 cannot convert CLIPBOARD selection to target 'STRING')
[fix] Shift pressed+released, then Insert: denied (xclip: Error: window id 0x200001 cannot convert CLIPBOARD selection to target 'STRING')
```

## Limits

- L1 The two displays were driven from the host, not from jails (G4). [T, in T6]
- L2 Both Ctrl keys share one flag, and so do both Shift keys. With the fix, releasing one Ctrl key while the other is still held clears the flag, so the next `v` is denied. That fails closed, and the broker's first version behaved the same. [X unless a maintainer asks]

## References

- `Related to #13`: issue #13 reports this bug among other items; the other items are fixed on `main` or are low-priority points from our earlier comment there. [the last line of the text, after both folds]

## Leave out

- How the bug was found, the earlier versions of this PR and its rebase, the `chflags` question on #13.
- The spec's "10-second" lease, which doesn't match the code's 20 seconds (not this PR).
- The maintainer's LLM instructions in the spec.
- Lab and tool details: hosts, KSM, VM UUIDs, internal names.
