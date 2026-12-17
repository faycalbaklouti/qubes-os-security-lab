# A crafted DHCP request makes the legacy Mini-OS stubdomain return four stack bytes

A guest that uses the legacy Mini-OS stubdomain can get four bytes of the stubdomain stack back in a DHCP offer. The DHCP server there looks up the requested-address option without checking that the option fits in the message. When a discover ends with that option code, the server reads past the message buffer on its stack. It copies four bytes from there into the `ciaddr` field of the offer it sends back.

This isn't a security issue. The bytes come from the stubdomain that serves only that guest, and that stubdomain holds no data of other qubes. The component also isn't shipped any more. Qubes OS 4.2 and 4.3 build only the Linux stubdomain, and a Qubes OS 4.3.2 dom0 has no legacy stubdomain image. The tracker already lists this bug in row 24 of advisory 62, with patch 32. This page adds the reply-side observation and an independent check of patch 32.

| | |
|---|---|
| Component | `qubes-vmm-xen-stubdom-legacy`, `stubdom-dhcp/dhcpserver.c` |
| Version | `main` at `63ae2dadc418`, the current default branch |
| Configuration | Qubes OS 4.1 only (end of life): an HVM qube with the `linux-stubdom` feature turned off |
| Who controls the input | the HVM guest itself |
| Evidence | the unmodified server source built against the signed lwIP 1.3.0 headers in a harness; not run in a stubdomain |

## Results

| Case | Stock | With patch 32 |
|---|---|---|
| DHCP discover with the requested-address code in the last options byte, ASan build | `stack-buffer-overflow`, read of 4 bytes at `dhcpserver.c:212` | no error, `ciaddr` is `00 00 00 00` |
| The same request, plain `-O2` build, stack filled with `0xa5` first | the offer carries `ciaddr` `a5 a5 a5 a5` | `ciaddr` is `00 00 00 00` |
| Control: requested address 10.9.8.7 early in the options | `ciaddr` is `0a 09 08 07` | `ciaddr` is `0a 09 08 07` |

From [`run-upstream.log`](run-upstream.log):

```text
READ of size 4 at 0x74150a8001a1 thread T0
    #0 0x571e96230063 in process_dhcp_msg /src/qubes-vmm-xen-stubdom-legacy/stubdom-dhcp/dhcpserver.c:212
    [80, 416) 'msg' (line 72) <== Memory access at offset 417 overflows this variable
crafted (REQUESTED_IP code at options[95], last byte): reply 288 bytes, op=2, ciaddr bytes = a5 a5 a5 a5
```

## How to run it

Unpack the lwIP 1.3.0 tarball as `lwip/` next to the scripts. Its SHA-256 is `772e4d550e07826665ed0528c071dd5404ef7dbe1825a38c8adbc2a00bca948f`, and its signature checks out against the key file that the repository ships. Then run `SRC=<path to dhcpserver.c> ./build-and-run.sh`. The driver calls the server's receive function directly. Only the lwIP buffer and UDP functions are stand-ins.

## Limits

Nothing ran in a real Mini-OS stubdomain, because no supported release ships one. A real stubdomain build lays out its stack differently. So the harness shows which bytes are read, not what a stubdomain holds there. The runt-frame part of the same tracker row was not reproduced here.

## Files

| File | What |
|---|---|
| `run-upstream.log`, `run-patch32.log` | both runs, stock and with patch 32 |
| `driver.c`, `build-and-run.sh`, `inc/` | the harness and the minimal lwIP port headers |

In the logs, `/src` and `/work` replace the internal work paths.

Written with AI assistance: Gemini 4 Neon found it in a static analysis sweep, Claude Opus 5.5 verified it and wrote this page, and no step was checked by hand.
