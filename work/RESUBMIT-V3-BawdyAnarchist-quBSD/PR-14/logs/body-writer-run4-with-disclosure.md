A malicious program in a jail's Xephyr display, while that display has the focus, can read text the user copied in another jail's display without the user pasting it. The broker is there to stop exactly this: its spec says the host-keyboard check "prevents a malicious (but focused) jail from stealing clipboard data without a legitimate, user-initiated paste action" ([spec](https://github.com/BawdyAnarchist/quBSD/blob/19a380f020bbe4329ff0e1ee1841b5d696db2156/c_code/xephyr-xclip-spec.md?plain=1#L123)). It needs the optional `xephyr-xclip` broker to be running and Ctrl to have been pressed once since the broker started, and any Ctrl+C counts. The copy must also be less than [20 seconds](https://github.com/BawdyAnarchist/quBSD/blob/19a380f020bbe4329ff0e1ee1841b5d696db2156/c_code/xephyr-xclip.c#L169) old, and the request must arrive within [50 ms](https://github.com/BawdyAnarchist/quBSD/blob/19a380f020bbe4329ff0e1ee1841b5d696db2156/c_code/xephyr-xclip.c#L71) of a plain `v` typed into the focused window. I reproduced this with the real broker: a second Xephyr display read text copied in the first after a Ctrl tap and a plain `v`, and again after Shift then `Insert`.

The broker follows Ctrl and Shift through the host display's raw XI2 key events. The [release branch](https://github.com/BawdyAnarchist/quBSD/blob/19a380f020bbe4329ff0e1ee1841b5d696db2156/c_code/xephyr-xclip.c#L769-L773) sets both flags to 1, the same as the press branch, so after the first press they never clear. From then on the broker treats Ctrl as held, and a plain `v` counts as Ctrl+V. Shift+Insert has the same mistake. The release branch now sets both flags to 0, so each one clears when its key goes up.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on FreeBSD 14.5 in a VM on `ff1a077`, with Xvfb as the host display and two Xephyr displays driven by `xdotool` and `xclip`. `main` hasn't changed the broker since then ([file history](https://github.com/BawdyAnarchist/quBSD/commits/19a380f020bbe4329ff0e1ee1841b5d696db2156/c_code/xephyr-xclip.c)). On `ff1a077`, Ctrl then a plain `v` was served in 3 of 3 runs, and so was Shift then `Insert`; with the fix, both were denied in 3 of 3. Ctrl+V and Shift+Insert were served on both builds, and a plain `v` with no Ctrl press was denied on both. I didn't test programs inside jails under a real Xorg session (the clients were `xclip` processes on the host), quBSD's installer, middle-click paste or lease expiry. The [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6a2a079081ef079de218e89360f808d807e937a5/proofs/BawdyAnarchist__quBSD__14-rebase-ff1a077/README.md) has the scripts, both full logs and the environment.

</details>

<details><summary>Decisive lines (first of 3 runs in each log)</summary>

Before, `ff1a077`:

```
$ sh clip-test.sh main
[main] Ctrl+V (normal paste)              : PASTE_SERVED
[main] Shift+Insert (normal paste)        : PASTE_SERVED
[main] Ctrl pressed+released, then plain v: PASTE_SERVED
[main] Shift pressed+released, then Insert: PASTE_SERVED
```

After, with the fix:

```
$ sh clip-test.sh fix
[fix] Ctrl+V (normal paste)              : PASTE_SERVED
[fix] Shift+Insert (normal paste)        : PASTE_SERVED
[fix] Ctrl pressed+released, then plain v: denied (xclip: Error: window id 0x200001 cannot convert CLIPBOARD selection to target 'STRING')
[fix] Shift pressed+released, then Insert: denied (xclip: Error: window id 0x200001 cannot convert CLIPBOARD selection to target 'STRING')
```

</details>

Related to #13

Written with AI assistance: AI models found the bug, wrote the patch and this description, and ran the tests in a FreeBSD 14.5 VM, with no manual check recorded.
