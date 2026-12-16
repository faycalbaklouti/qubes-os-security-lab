A keypress message from the GUI daemon with a keycode of 256 or more makes the Windows GUI agent read past its 256-entry keymap tables. With a large keycode the agent crashes, and the GUI watchdog service restarts it about a second later. The stock GUI daemon never sends such keycodes because X11 keycodes stop at 255. So this is defense in depth, not a security fix.

The keypress handler passes the message's 32-bit keycode to key synthesis, which indexes the scancode and name tables without checking it.

The agent now warns and ignores keycodes of 256 or more as soon as it reads the message. This happens before CapsLock sync, key synthesis and the Ctrl+Shift+Del check, so invalid messages change nothing in the qube. 

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2 in a Windows 11 qube with Qubes Windows Tools 4.3.0, replacing only `gui-agent.exe` with an EWDK Release build with no warnings.
A test build of qubes-guid 4.3.20 sent F12 as keycode 0x41414141.
The stock agent and master built the same way crashed on F12 and were restarted about a second later, while this branch logged a warning and kept running.
In all three runs, Notepad got the text typed before and after F12 and a word typed with CapsLock on.
I didn't test Windows 10, seamless mode or Ctrl+Shift+Del, and the full logs, screenshots and the test daemon's diff are on the proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-gui-agent-windows__16/README.md

</details>

<details><summary>Agent log lines</summary>

Stock crashed on F12 and restarted about a second later:

```
07:38:11.066584245 key F12 (sent to the qube as the test keycode)
[20261216.073811.089-6376-E] ErrUEF: Unhandled exception c0000005 at 00007FF6D7D76DD9, flags: 0
[20261216.073811.953-7644-I] LogInit: Log started, module name: gui-agent
```

Master built the same way crashed at the same code offset:

```
07:42:51.385894272 key F12 (sent to the qube as the test keycode)
[20261216.074251.409-6324-E] ErrUEF: Unhandled exception c0000005 at 00007FF78FDC6DD9, flags: 0
[20261216.074252.411-7628-I] LogInit: Log started, module name: gui-agent
```

This branch warned on both press and release. No new agent log started:

```
07:40:30.046143484 key F12 (sent to the qube as the test keycode)
[20261216.074030.111-5840-W] HandleKeypress: ignoring invalid keycode 0x41414141
[20261216.074030.116-5840-W] HandleKeypress: ignoring invalid keycode 0x41414141
```

</details>

Written with AI assistance: AI models found the bug, wrote the patch, the commit message and this text, and ran the builds and the live test on bare-metal Qubes OS 4.3.2, with no step checked by hand.
