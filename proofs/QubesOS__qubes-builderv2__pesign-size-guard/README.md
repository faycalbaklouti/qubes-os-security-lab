# The PE signing service in the Qubes builder cuts large images, and its size check can't fire

The PE signing service in the Qubes builder should refuse input of 100 MiB or more, but it reads at most 100,000,000 bytes. The service is `rpc/qubesbuilder.PESign` in `qubes-builderv2`. It reads its input with `head --bytes=100MB`, so its check for 104,857,600 bytes or more can never be true. The service cuts a larger image to 100,000,000 bytes and hands it to `pesign` without a message.

The input comes from the build of Qubes OS itself, and this test showed truncation, not a security impact. Verdict: `bug:low`, kept in this tracker.

[Advisory 53](../../advisories/02-outside-threat-model-worth-fixing/53-HIGH-OPTIN-qubes-archlinux-template-pacman-master-secret-key-builderv2-and-extra-repos.md) lists it in row 2 of its summary table. The `qubes-builderv2` patch in [the e4 patch set](../../patches/verified/expansion/e4-qubes-extra/README.md) fixes it in this service and in the two Windows signing services, which read their input the same way. This audit reproduced the bug with its own harness.

## Result

The shipped script ran unchanged, with `pesign` replaced by a stub that reports the size of the file it gets and copies it to the output (`logs/pesign-harness.log`):

```text
shipped, 105 MiB input=110100480 rc=0 stdout_bytes=100000000 stderr=STUB_PESIGN_INPUT_BYTES=100000000 
shipped, 50 MiB input=52428800 rc=0 stdout_bytes=52428800 stderr=STUB_PESIGN_INPUT_BYTES=52428800 
changed, 105 MiB input=110100480 rc=1 stdout_bytes=41 stderr=
changed, 50 MiB input=52428800 rc=0 stdout_bytes=52428800 stderr=STUB_PESIGN_INPUT_BYTES=52428800 
shipped again, 105 MiB input=110100480 rc=0 stdout_bytes=100000000 stderr=STUB_PESIGN_INPUT_BYTES=100000000 
```

"changed" is the script with one line edited, `head --bytes=$((100 * 1024 * 1024))`. The 41 bytes it returns are its abort message, `Input size is at least 100MiB. Aborting.`

The two numbers behind it (section E2 of the [source check](../QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/logs/source-check.log)):

```text
head --bytes=100MB </dev/zero | wc -c -> 100000000
$((100 * 1024 * 1024)) -> 104857600
```

The code is [lines 33 to 40 of `rpc/qubesbuilder.PESign`](https://github.com/QubesOS/qubes-builderv2/blob/12fc331b832e7384ceeba902a2af6978464857cc/rpc/qubesbuilder.PESign#L33-L40).

## Which builds use this service

The unified Xen image of `qubes-vmm-xen-unified` is signed through this service. Its spec sends the image to the socket `/var/run/qubes-pesign`, which leads to this service over qrexec (sections B2 and E4 of the source check). An image built as that package builds it would be about 282 MB, a sum of measured parts explained in the [image builder folder](../QubesOS__qubes-vmm-xen-unified__generate-boot-img/README.md). The service would pass the first 100,000,000 bytes of it to `pesign`. The spec file then only checks that the result isn't empty.

The audit didn't test whether the real `pesign` rejects or signs a truncated image.

The abort message and the signed image both use standard output. A caller that only checks for non-empty output would take the message for an image. This is a note on the script, not a tested case.

## Setup

| Run | Where | What |
|---|---|---|
| `logs/pesign-harness.log` | Ubuntu 24.04, GNU coreutils 9.4 | script fetched at commit `12fc331`, stub `pesign`, five runs |
| `logs/pesign-verify.log` | same kind of host, earlier the same day | the finder's run with its own harness, same five results |
| `logs/head-100MB.log` | same | the verifier's check of the two numbers |

No Qubes system is needed: the script is plain bash. Lab host names are replaced in the logs.

## Reproduce

```sh
bash scripts/pesign-harness.sh
```

It downloads the script at the pinned commit, puts a stub `pesign` first in `PATH`, and prints the five lines above. It needs about 200 MB of temporary space, because the script keeps the payload and its signed copy.

## Not tested

- The real `pesign` and a real signing key.
- The service running under qrexec in a builder setup.
- The prototype patch beyond these runs. It is the one-line change shown above, written to test the finding. It was not reviewed or sent anywhere. The earlier patch makes the same change with `head --bytes=100M`.

## Files

| File | Content |
|---|---|
| `scripts/pesign-harness.sh`, `logs/pesign-harness.log` | the harness and its output |
| `logs/pesign-verify.log` | the finder's run |
| `logs/head-100MB.log` | the verifier's run |
| `patches/qubes-builderv2-pesign-size-guard.patch` | the one-line prototype change |

Models used: finding by Claude Opus 5.5 and Gemini 4 Neon, verification by Claude Fable 5.2, prototype patch by Claude Opus 5.5, repeat run by Claude Fable 5.2, source check by Claude Fable 5.2 and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.
