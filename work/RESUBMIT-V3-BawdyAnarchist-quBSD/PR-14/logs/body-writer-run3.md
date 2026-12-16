A program in a jail whose Xephyr display has the focus can read text the user copied in another jail's display, without the user pasting it. The broker exists to stop exactly this ([spec](https://github.com/BawdyAnarchist/quBSD/blob/19a380f020bbe4329ff0e1ee1841b5d696db2156/c_code/xephyr-xclip-spec.md?plain=1#L123)). It needs the optional `xephyr-xclip` broker, a copy less than [20 seconds](https://github.com/BawdyAnarchist/quBSD/blob/19a380f020bbe4329ff0e1ee1841b5d696db2156/c_code/xephyr-xclip.c#L169) old, and one Ctrl press since the broker started, which any Ctrl+C provides. After that, a plain `v` typed into the focused window lets a request through for the next [50 ms](https://github.com/BawdyAnarchist/quBSD/blob/19a380f020bbe4329ff0e1ee1841b5d696db2156/c_code/xephyr-xclip.c#L71). The focused program sees that key, so it can time its request to it. I reproduced this with the real broker: a second Xephyr display read text copied in the first after a Ctrl tap and a plain `v`, and Shift followed by `Insert` did the same.

The broker tracks Ctrl and Shift through the host display's raw key events. The [release branch](https://github.com/BawdyAnarchist/quBSD/blob/19a380f020bbe4329ff0e1ee1841b5d696db2156/c_code/xephyr-xclip.c#L769-L773) sets both flags to 1, the same as the press branch, so they never clear after the first press. From then on the broker treats Ctrl as held and counts a plain `v` as Ctrl+V. Shift+Insert has the same problem. The release branch now sets both flags to 0, so each flag clears when its key goes up.

Related to #13

<details><summary><strong>Testing and verification</strong></summary>

I ran this on `ff1a077` on FreeBSD 14.5 in a VM, with Xvfb as the host display and two Xephyr displays driven by `xdotool` and `xclip`. The broker hasn't changed on `main` since then ([history](https://github.com/BawdyAnarchist/quBSD/commits/19a380f020bbe4329ff0e1ee1841b5d696db2156/c_code/xephyr-xclip.c)).
On `ff1a077`, Ctrl then a plain `v`, and Shift then `Insert`, were served in 3 of 3 runs, and with the fix both were denied in 3 of 3.
Ctrl+V and Shift+Insert were served on both builds, and a plain `v` with no Ctrl press was denied on both.
I didn't test programs inside jails under a real Xorg session, because the clients were `xclip` on the host, and I also didn't test quBSD's installer, middle-click paste or lease expiry.
The [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6a2a079081ef079de218e89360f808d807e937a5/proofs/BawdyAnarchist__quBSD__14-rebase-ff1a077/README.md) has the scripts, both full logs and the environment.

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
