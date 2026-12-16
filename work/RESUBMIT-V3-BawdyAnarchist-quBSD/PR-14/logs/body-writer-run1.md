A program in a jail can read text the user copied in another jail's display without the user pasting it. It only needs its own Xephyr window to have the focus. I showed this with the real broker and two Xephyr displays. After a Ctrl tap and a plain `v`, the second display read text copied in the first, and Shift followed by `Insert` did the same. With this change, both requests were denied.

This only affects users who run the optional `xephyr-xclip` broker. Ctrl must have been pressed once since the broker started, and any Ctrl+C counts. The copy must also be less than [20 seconds](https://github.com/BawdyAnarchist/quBSD/blob/19a380f020bbe4329ff0e1ee1841b5d696db2156/c_code/xephyr-xclip.c#L169) old. After that, a plain `v` typed into the focused window opens the [50 ms paste window](https://github.com/BawdyAnarchist/quBSD/blob/19a380f020bbe4329ff0e1ee1841b5d696db2156/c_code/xephyr-xclip.c#L71). The program receives that key, so it can probably time its request to it. The spec says the host keyboard check exists to [stop exactly this](https://github.com/BawdyAnarchist/quBSD/blob/19a380f020bbe4329ff0e1ee1841b5d696db2156/c_code/xephyr-xclip-spec.md?plain=1#L123).

The broker follows Ctrl and Shift through the host display's raw key events. The release branch set both flags to 1, the same as the press branch, so once a key was pressed its flag never cleared. From then on a plain `v` counted as Ctrl+V, and `Insert` counted as Shift+Insert. This change sets the flags to 0 on release. Ctrl+V, Shift+Insert and middle-click paste work as before.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on FreeBSD 14.5-RELEASE-p5 in a VM. The host display was Xvfb with bspwm, with two Xephyr displays, `xdotool` for the host keys and `xclip` for the copy and the request. On `ff1a077`, Ctrl then a plain `v` was served 3 of 3 times, and so was Shift then `Insert`. With the fix, both were denied 3 of 3. Ctrl+V and Shift+Insert were served on both builds, and a plain `v` with no earlier Ctrl press was denied on both. I didn't test programs inside real jails under Xorg, the installer, middle-click paste or lease expiry. `main` hasn't changed the broker since `ff1a077`, and the scripts, full logs and environment are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6a2a079081ef079de218e89360f808d807e937a5/proofs/BawdyAnarchist__quBSD__14-rebase-ff1a077/README.md).

</details>

<details><summary>Decisive lines (first of 3 runs each)</summary>

Before, `ff1a077`:

```
[main] Ctrl+V (normal paste)              : PASTE_SERVED
[main] Shift+Insert (normal paste)        : PASTE_SERVED
[main] Ctrl pressed+released, then plain v: PASTE_SERVED
[main] Shift pressed+released, then Insert: PASTE_SERVED
```

After, with the fix:

```
[fix] Ctrl+V (normal paste)              : PASTE_SERVED
[fix] Shift+Insert (normal paste)        : PASTE_SERVED
[fix] Ctrl pressed+released, then plain v: denied (xclip: Error: window id 0x200001 cannot convert CLIPBOARD selection to target 'STRING')
[fix] Shift pressed+released, then Insert: denied (xclip: Error: window id 0x200001 cannot convert CLIPBOARD selection to target 'STRING')
```

</details>

Related to #13
