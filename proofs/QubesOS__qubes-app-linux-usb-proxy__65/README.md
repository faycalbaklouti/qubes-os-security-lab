# qubes-app-linux-usb-proxy#65: `qvm-usb detach` fails on `main`; fixed by the PR (bare-metal Qubes 4.3.2)

Upstream: [QubesOS/qubes-app-linux-usb-proxy#65](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/65) (head `a6c13960dbdf`), issue [QubesOS/qubes-issues#11379](https://github.com/QubesOS/qubes-issues/issues/11379).

On `main` (`4591e95c`), a USB device attached with `qvm-usb attach` can't be detached again: `qvm-usb detach` fails with `Device 1-1 not found or not attached to any VM!` and the stick stays in the frontend qube until that qube shuts down. dom0 also reports the attached device with the frontend as its backend and reads its description from the frontend's QubesDB. With the PR, attach and detach work as with the released 4.3.6 package. The released packages (4.3.6 installed, and the `v4.3.8` tag) do not contain the regressing commit `fbe494a2`, so only `main` is affected.

## Result

| dom0 package | `get_attached_devices(front)` reports | `qvm-usb detach front e2e-b2b-usb:1-1` | stick still in frontend (`lsusb`) |
|---|---|---|---|
| shipped `qubes-usb-proxy-dom0-4.3.6-1.fc41` | `backend_domain=e2e-b2b-usb` | rc=0 | 0 |
| `main` 4591e95c (`4.3.8-1.b2b.main`) | `backend_domain=e2e-b2b-front`, `'?******: unknown vendor unknown usb device'` | `Error: Device detach failed: Device 1-1 not found or not attached to any VM!` rc=1 | 1 |
| PR head a6c13960 (`4.3.8-1.b2b.pr65`) | `backend_domain=e2e-b2b-usb` | rc=0 | 0 |

The same holds when the device was attached before a `qubesd` restart (case B in each log): `main` fails, the PR detaches.

## Environment

- Bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel 6.18.66-2.qubes.fc41, `qubes-core-dom0-4.3.53-1.fc41`, `python3-qubesadmin-4.3.36-1.fc41`. dom0 boot_id `ef0697c8-6fe4-404b-a5cb-a2e10a927de9`. KSM off (`/sys/kernel/mm/ksm/run` = 0).
- Qubes: `e2e-b2b-usb` (USB backend) and `e2e-b2b-front` (frontend), both from a clone of `fedora-44-xfce` with `qubes-usb-proxy-4.3.6-1.fc44`.
- USB device: a real USB mass-storage device made by the kernel's `dummy_hcd` + configfs gadget (`usb_f_mass_storage`) inside `e2e-b2b-usb` (`gadget.sh`), seen by Qubes as `e2e-b2b-usb:1-1  USB_Storage: Linux Foundation Multifunction Composite Gadget`.
- dom0 RPMs built from the PR's tree and from `main` with the repo's own `rpm_spec/qubes-usb-proxy-dom0.spec.in` in a `fedora:41` container (`build.sh`, `inner.sh`, `runbuilds.sh`); the shipped 4.3.6 RPM was re-downloaded from the Qubes repo (`rpm -K` signatures OK, same SIGMD5 as installed) to restore.

## Commands

`usb-all.sh` runs everything under `flock /root/e2e/LOCK`: `run-usb.sh` on the shipped package, `rpm -Uvh --oldpackage` of the `main` build + `systemctl restart qubesd`, `run-usb.sh`, the same for the PR build, then restore of 4.3.6 (`rpm -V` clean, no suspended device-mapper targets: `usb-restore.txt`).

## Logs

- `usb-shipped.txt`: shipped 4.3.6 (baseline, works)
- `usb-before-main.txt`: `main` 4591e95c (fails)
- `usb-after-pr65.txt`: PR head a6c13960 (works)
- `usb-restore.txt`: restore check

## Not covered

- Only one backend qube and one USB device; no GUI (devices widget) detach was clicked. The widget uses the same admin API call as `qvm-usb detach`.
- The PR's unit tests (`TC_30_USBProxy_core3`) were not rerun here; their earlier output is in `proofs/QubesOS__qubes-issues__11379/`.
- All throwaway qubes and files were removed afterwards.

<!-- models: QubesOS/qubes-app-linux-usb-proxy#65 and QubesOS/qubes-issues#11379 -->
## Models used for each step of QubesOS/qubes-app-linux-usb-proxy#65 and QubesOS/qubes-issues#11379

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB: no record ties the finding to a session) |
| verification | original: Claude Opus 5.5 (B2B, L4-e2e-net), Claude Fable 5.2 and Gemini 4 Carbon (advisory review field); withdrawal evidence: Claude Opus 5.5 (RESUBMIT-CODE-app-linux-usb-proxy-w2 and this lane) |
| code | none ships; the withdrawn patch a6c13960 was written by Gemini 4 Carbon (RESUBMIT-ATTRIB DEEP-ATTRIB) |
| review | original: Claude Opus 5.5 (JQ5-B2B), earlier plan council RESUBMIT-CODE-usb-proxy-w2-PR65: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, this lane's plan council: GPT 6.3 Astra (rounds 1-2), reply rounds of both comments: GPT 6.3 Astra |
| text | Claude Fable 5.1 (prose_writer.py, both comments); fact sheets and disclosure line by Claude Opus 5.5 |
| kind judgement | unchanged [bug:mid] (original judgement unknown); no re-judge for a withdrawal |
<!-- /models: QubesOS/qubes-app-linux-usb-proxy#65 and QubesOS/qubes-issues#11379 -->

<!-- models: QubesOS/qubes-issues#11379 -->
## Models used for each step of QubesOS/qubes-issues#11379

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB: no record ties the finding to a session) |
| verification | original: Claude Opus 5.5 (B2B, L4-e2e-net), Claude Fable 5.2 and Gemini 4 Carbon (advisory review field); withdrawal evidence: Claude Opus 5.5 (RESUBMIT-CODE-app-linux-usb-proxy-w2 and this lane) |
| code | none ships; the withdrawn patch a6c13960 was written by Gemini 4 Carbon (RESUBMIT-ATTRIB DEEP-ATTRIB) |
| review | original: Claude Opus 5.5 (JQ5-B2B), earlier plan council RESUBMIT-CODE-usb-proxy-w2-PR65: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, this lane's plan council: GPT 6.3 Astra (rounds 1-2), reply rounds of both comments: GPT 6.3 Astra |
| text | Claude Fable 5.1 (prose_writer.py, both comments); fact sheets and disclosure line by Claude Opus 5.5 |
| kind judgement | unchanged [bug:mid] (original judgement unknown); no re-judge for a withdrawal |
<!-- /models: QubesOS/qubes-issues#11379 -->

<!-- models: QubesOS/qubes-app-linux-usb-proxy#65 -->
## Models used for each step of QubesOS/qubes-app-linux-usb-proxy#65

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB: no record ties the finding to a session) |
| verification | original: Claude Opus 5.5 (B2B, L4-e2e-net), Claude Fable 5.2 and Gemini 4 Carbon (advisory review field); withdrawal evidence: Claude Opus 5.5 (RESUBMIT-CODE-app-linux-usb-proxy-w2 and this lane) |
| code | none ships; the withdrawn patch a6c13960 was written by Gemini 4 Carbon (RESUBMIT-ATTRIB DEEP-ATTRIB) |
| review | original: Claude Opus 5.5 (JQ5-B2B), earlier plan council RESUBMIT-CODE-usb-proxy-w2-PR65: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, this lane's plan council: GPT 6.3 Astra (rounds 1-2), reply rounds of both comments: GPT 6.3 Astra |
| text | Claude Fable 5.1 (prose_writer.py, both comments); fact sheets and disclosure line by Claude Opus 5.5 |
| kind judgement | unchanged [bug:mid] (original judgement unknown); no re-judge for a withdrawal |
<!-- /models: QubesOS/qubes-app-linux-usb-proxy#65 -->
