# Proof: qubes.GetImageRGBA image coder allowlist

Finding: any qube permitted to fetch an image from another qube can make the target qube overwrite or read files as its user. The caller passes an arbitrary GraphicsMagick coder, for example `msl:-`, to the `qubes.GetImageRGBA` service. A compromised limited GuiVM such as `sys-gui` holds that permission for displayed AppVMs to fetch their icons. The default policy answers a direct inter-VM call with `ask`.

Fix: [QubesOS/qubes-core-agent-linux#PR_NUM](https://github.com/QubesOS/qubes-core-agent-linux/pull/PR_NUM), for [QubesOS/qubes-issues#ISSUE_NUM](https://github.com/QubesOS/qubes-issues/issues/ISSUE_NUM). The PR is ready to merge, with live Qubes OS 4.3.2 before and after proof.

| Item | Ref | Purpose |
| --- | --- | --- |
| Base | `b7b82087aaf33042bae818978a7606c12079c11d` | upstream `main` the patches apply to |
| Commit 1 | `9f84fdfb6622d21e30757c6623a88034237f3819` | `qubes.GetImageRGBA: allow only safe image coders`, tree `4af714dbf23ade315fb25699b1e255246b94a5f7` |
| Commit 2 | `0d990f738dc5fae4a288e853ce1fd7e1a0343d20` | `qubesagent/test_getimgrgba: test image coder allowlist`, tree `528f296682f0321fcc481390be597f594d709e11` |

## Files

<details><summary>Files in this proof folder</summary>

```text
0001-qubes.GetImageRGBA-allow-only-safe-image-coders.patch  production fix in qubes-rpc/qubes.GetImageRGBA
0002-qubesagent-test_getimgrgba-test-image-coder-allowlis.patch  tests in qubesagent/test_getimgrgba.py
review-r2-gemini-neon.md  independent cross-family review, verdict SHIP on the final tree
live-qubes-4.3.2.log  live Qubes OS 4.3.2 qrexec-client before, after and regression log
```

</details>

## Verification

Checked with GraphicsMagick 1.3.42 and rsvg-convert 2.58.0 on Linux. Unit tests ran against the base script, the fix alone, and both commits. The base script with the new tests fails 11 assertions, the fix alone passes the 3 existing SVG tests, and both commits pass all 10 tests. Real-tool probes show these results:

| Probe | Base script | Fixed script |
| --- | --- | --- |
| `msl:-` with `<read>` and `<write>` | writes `written.bin`, 16 bytes | `rc=1`, `Unsupported image format: msl`, no file |
| `msl:-` `gray:` read into `leak.png` | `leak.png` created, readback returns secret bytes | `rc=1`, refused |
| `xbm:-` with PostScript or PDF polyglot | `rc=0`, 20 bytes, no delegate runs | `rc=0`, same output, `gm convert` locked to `XBM:` |
| `xbm:-` with XML or HTML polyglot | `rc=1`, `Improper image header`, no delegate runs | `rc=1`, `Improper image header`, no delegate runs |
| bare `-` with `%!PS-Adobe-3.0` and stub `gs` | `gs` runs | `gs` does not run |
| `svg:-` with `/tmp` sibling `<image>` and `<xi:include>` | 100 opaque pixels, colour leaked | 0 opaque pixels, no leak |

A live Qubes OS 4.3.2 run called an unmodified Fedora AppVM from dom0 over `qrexec-client`, with the current GraphicsMagick and librsvg2-tools RPMs installed (versions in the fold). The run overlaid the fixed service script from commit `9f84fdfb` inside the running AppVM without rebuilding the RPM, then restored the original file. `rpm -V qubes-core-agent` reported no differences. The same `msl:-` write stream created a 67-byte file before the overlay, then failed with `Unsupported image format: msl` and created no file after it. PNG, SVG and `xdgicon:` calls returned valid headers over the same channel.

<details><summary>Live Qubes OS 4.3.2 qrexec-client log, before, after and regression</summary>

```text
qubes-core-agent-4.3.47-1.fc44.x86_64
GraphicsMagick-1.3.45-7.fc44.x86_64
librsvg2-tools-2.62.3-1.fc44.x86_64
BEFORE_MSL_RC=1
BEFORE_MSL_ERR=gm convert: Memory allocation failed (-).
-rw-r--r--. 1 user user 67 Dec 27 19:59 /tmp/msl-written.png
AFTER_MSL_RC=1
AFTER_MSL_ERR=Unsupported image format: msl
NOT_CREATED
AFTER_PNG_RC=0 HEADER=2 2 BYTES=20
AFTER_SVG_RC=0 HEADER=4 4 BYTES=68
AFTER_XDG_RC=0 HEADER=48 48 BYTES=9222
RPM_V_AGENT=0
```

</details>

### Unit test arms

```text
# arm 1: base b7b8208 script + commit 2 tests
Ran 10 tests in 0.854s

FAILED (failures=11)

# arm 2: commit 1 alone, 3 existing SVG tests
Ran 3 tests in 0.107s

OK

# arm 3: both commits
$ PYTHONPATH="test-packages:." python3 -m unittest qubesagent.test_getimgrgba -v
Ran 10 tests in 0.795s
OK

$ PYTHONPATH="test-packages:." python3 -m pytest qubesagent/test_getimgrgba.py -q
10 passed in 0.77s
```

### Real-tool probes on base and fixed scripts

```text
BASE msl rgba write: rc 1 written.bin True bytes 16
  err: gm convert: No pixels defined in cache (/tmp/qimg-3H4KLjuY).
  hex: 42 45 4e 49 47 4e 5f 4d 41 52 4b ff 45 52 5f ff
FIXED msl rgba write: rc 1 written2.bin False bytes 0
  err: Unsupported image format: msl
BASE msl gray read: rc 1 leak.png True bytes 70
  err: gm convert: No pixels defined in cache (/tmp/qimg-mvuDW37N).
  readback: rc 0 bytes 20 hdr b'4 1\nAAA\xffBBB\xffCCC\xffDDD\xff'
FIXED msl gray read: rc 1 leak.png False bytes 0
  err: Unsupported image format: msl
BASE xbm polyglot b'%!PS-': rc 0 out b'2 2\n\xff\xff' bytes 20 gs-ran False err []
FIXED xbm polyglot b'%!PS-': rc 0 out b'2 2\n\xff\xff' bytes 20 gs-ran False err []
BASE xbm polyglot b'<?xml': rc 1 out b'10 10\n' bytes 6 gs-ran False err ['gm convert: Improper image header (/tmp/qimg-gFjSLqDw).']
FIXED xbm polyglot b'<?xml': rc 1 out b'10 10\n' bytes 6 gs-ran False err ['gm convert: Improper image header (/tmp/qimg-p1Bwd2Vq.d/input).']
BASE xbm polyglot b'%PDF-': rc 0 out b'2 2\n\xff\xff' bytes 20 gs-ran False err []
FIXED xbm polyglot b'%PDF-': rc 0 out b'2 2\n\xff\xff' bytes 20 gs-ran False err []
BASE xbm polyglot b'<html': rc 1 out b'2 2\n' bytes 4 gs-ran False err ['gm convert: Improper image header (/tmp/qimg-klJp0UaX).']
FIXED xbm polyglot b'<html': rc 1 out b'2 2\n' bytes 4 gs-ran False err ['gm convert: Improper image header (/tmp/qimg-nWtHW0f4.d/input).']
BASE ps bare dash: rc 1 gs-ran True err gm identify: "gs" "-q" "-dBATCH" "-dSAFER" "-dMaxBitmap=50000000" "-dNOPAUSE" "-sDEVICE=pnmraw" "-dTextAlphaBits=4" "-dGraphicsAlphaBits=4" "-r72x72" "-g612x792" "-sOutputFile=/tmp/gm2c3pwQ" "--" "/tmp/gmqyn3qb" "-c" "quit".
FIXED ps bare dash: rc 1 gs-ran False err gm identify: Coder did not return an image (this is a bug, please report it!) (/tmp/qimg-pygOLPwM.d/input).
BASE rsvg sibling svg:-: rc 0 nonzero_alpha_px 100 leak_123456 True
  err1: []
FIXED rsvg sibling svg:-: rc 0 nonzero_alpha_px 0 leak_123456 False
  err1: []
```

### Static checks

```text
$ sh -n qubes-rpc/qubes.GetImageRGBA && echo 'sh -n OK' && shellcheck -e SC1117 qubes-rpc/qubes.GetImageRGBA && echo 'shellcheck OK'
sh -n OK
shellcheck OK
$ python3 -m py_compile qubesagent/test_getimgrgba.py && echo py_compile OK
py_compile OK
$ black -l80 --check qubesagent/test_getimgrgba.py 2>&1; echo "rc=$?"
would reformat qubesagent/test_getimgrgba.py

Oh no! 💥 💔 💥
1 file would be reformatted.
rc=1
$ pylint qubesagent/test_getimgrgba.py | grep 'rated at'
Your code has been rated at 9.37/10 (previous run: 9.37/10, +0.00) -- below fail-under threshold (10)
```

`black --check` reports the file would be reformatted because the pre-existing test file uses single quotes and the repository guide does not run black here. `pylint` rates the file 9.37/10 and reports 9 messages: one pre-existing missing class docstring, seven new missing test method docstrings and one long line (104/100).

## Models used

<details><summary>Per-step model table</summary>

| Step | Model |
| --- | --- |
| Discovery | Gemini 4 Carbon |
| Triage | Gemini 4 Neon and Gemini 4 Carbon |
| Fix and tests | Claude Sonnet 5.6 |
| Code reviews | Gemini 4 Neon |
| Prose | Claude Sonnet 5.6 |
| Prose review | Gemini 4 Neon |
| Live Qubes OS 4.3.2 verification | Automated run on Qubes OS 4.3.2 dom0 and AppVM (no check by hand) |

</details>

Written with AI assistance: Claude Sonnet 5.6 wrote the code, tests and prose, Gemini 4 Neon reviewed them, and an automated Qubes OS 4.3.2 run verified the service with no manual check.
