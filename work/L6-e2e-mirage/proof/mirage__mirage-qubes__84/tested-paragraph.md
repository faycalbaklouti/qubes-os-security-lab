### Tested

I built two Mirage 4.11 Xen unikernels reproducibly against this PR (`96213ff1`) and against `main` (`9196ab92`). The first is a PVH test unikernel that talks `Qubes.DB`, `Qubes.GUI` and `Qubes.RExec` over real vchan to a Fedora 44 peer qube. The second is `qubes-mirage-firewall` `1c582c8`, run as a ProxyVM. Both ran on bare-metal Qubes OS 4.3.2 (Xen 4.19.6, KSM off). The firewall passed rules sync, `qubes.SetDateTime`, ping, DNS, UDP and HTTP identically on both builds. Full logs, hashes and setup are in <PROOF_URL>.

```
read_line   main: "alpha", then len=0 preview="" forever    PR: "alpha", "beta", 60,000-byte line, EOF
clipboard   main: Got invalid CLIPBOARD_DATA msg from dom0   PR: Clipboard_data: "hello-qubes-clipboard"
QubesDB     main: Not_found (64-byte key)                    PR: key synced, later writes ACKed (ty=7)
lengths     main: Invalid_argument("String.sub / Bytes.sub") PR: Failure("Invalid qrexec message length -1")
```

Two branches weren't reached over live vchan: the invalid-port `exec_params` error and the 0-byte `DATA_EXIT_CODE`. The OCaml harness tests still cover them.
