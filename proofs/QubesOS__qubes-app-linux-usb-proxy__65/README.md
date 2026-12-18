# qubes-app-linux-usb-proxy#65: `qvm-usb detach` failed on `main`, and the PR's first version fixed it

On the tested main branch, an attached USB device could not be detached. The stick stayed in the frontend qube until that qube shut down. dom0 also reported the attached device with the frontend as its backend, and it read the device description from the frontend's QubesDB. With the first version of the pull request, attach and detach worked as with the released 4.3.6 package. The runs were on Qubes OS 4.3.2 on physical hardware, and the logs are [`usb-before-main.txt`](usb-before-main.txt) and [`usb-after-pr65.txt`](usb-after-pr65.txt).

Only `main` was affected. The released packages, the installed 4.3.6 and the `v4.3.8` tag, do not contain the commit that caused it, `fbe494a2`.

The tested code is no longer upstream. On 15 December 2026, main reverted `fbe494a` as `9d4e53d`. [QubesOS/qubes-app-linux-usb-proxy#65](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/65) now restores that change with fixes, and the [record of its current version](../QubesOS__qubes-app-linux-usb-proxy__65-review-17dec/README.md) tests it. This page tested the PR head `a6c13960dbdf`. The issue, [QubesOS/qubes-issues#11379](https://github.com/QubesOS/qubes-issues/issues/11379), was closed when checked on 17 December 2026.

## Result

The qubes appear by role here and by names starting with `e2e-` in the logs. Before each check, the device was attached with `qvm-usb attach`.

### What dom0 reports for the attached device

The call is `get_attached_devices(front)`.

| Build | What it reports |
|---|---|
| shipped 4.3.6 | `backend_domain` is the backend qube |
| `main` 4591e95c | `backend_domain` is the frontend qube, with `'?******: unknown vendor unknown usb device'` |
| PR head a6c13960 | `backend_domain` is the backend qube |

### Detaching with `qvm-usb detach`

| Build | Result |
|---|---|
| shipped 4.3.6 | rc=0, and `lsusb` in the frontend shows 0 sticks |
| `main` 4591e95c | `Error: Device detach failed: Device 1-1 not found or not attached to any VM!` rc=1, and `lsusb` in the frontend still shows 1 stick |
| PR head a6c13960 | rc=0, and `lsusb` in the frontend shows 0 sticks |

In case B of each log, the device was attached before a `qubesd` restart. Detach failed on `main` and worked with the PR.

The three builds are:

- shipped: `qubes-usb-proxy-dom0-4.3.6-1.fc41`
- `main` 4591e95c: `4.3.8-1.b2b.main`
- PR head a6c13960: `4.3.8-1.b2b.pr65`

## Environment

- Qubes OS 4.3.2 on physical hardware, Xen 4.19.6, dom0 kernel 6.18.66-2.qubes.fc41.
- dom0 packages: `qubes-core-dom0-4.3.53-1.fc41` and `python3-qubesadmin-4.3.36-1.fc41`.
- The dom0 boot_id was `ef0697c8-6fe4-404b-a5cb-a2e10a927de9`.
- KSM was off (`/sys/kernel/mm/ksm/run` = 0). This functional test measures no timing or memory.
- The USB backend and the frontend are throwaway qubes from a clone of `fedora-44-xfce` with `qubes-usb-proxy-4.3.6-1.fc44`.
- The kernel's `dummy_hcd` and a configfs gadget (`usb_f_mass_storage`) create the mass-storage device in the backend. No physical USB hardware was used. The script is [`gadget.sh`](gadget.sh).
- Qubes sees it as `1-1` of the backend, `USB_Storage: Linux Foundation Multifunction Composite Gadget`.

The dom0 RPMs were built from the PR's tree and from main in a `fedora:41` container. [`build.sh`](build.sh) fetches the sources. [`runbuilds.sh`](runbuilds.sh) then runs [`inner.sh`](inner.sh) in a container for each build. The build used the repository's own `rpm_spec/qubes-usb-proxy-dom0.spec.in`. The shipped 4.3.6 RPM was downloaded again from the Qubes repository to restore it. `rpm -K` reported its signatures OK, with the same SIGMD5 as the installed one.

## Commands

[`usb-all.sh`](usb-all.sh) runs everything under `flock /root/e2e/LOCK`:

1. [`run-usb.sh`](run-usb.sh) on the shipped package.
2. Install the main build with `rpm -Uvh --oldpackage` and run `systemctl restart qubesd`. Then run `run-usb.sh` again.
3. The same for the PR build.
4. The restore of 4.3.6, with `rpm -V` clean and no suspended device-mapper targets ([`usb-restore.txt`](usb-restore.txt)).

## Logs

- [`usb-shipped.txt`](usb-shipped.txt): shipped 4.3.6, the baseline, which works.
- [`usb-before-main.txt`](usb-before-main.txt): `main` 4591e95c, which fails.
- [`usb-after-pr65.txt`](usb-after-pr65.txt): the PR head a6c13960, which works.
- [`usb-restore.txt`](usb-restore.txt): the restore check.

## Not covered

- Only one backend qube and one USB device. No detach was clicked in the devices widget, which uses the same admin API call as `qvm-usb detach`.
- The PR's unit tests (`TC_30_USBProxy_core3`) were not run again here. Their earlier output is in [`proofs/QubesOS__qubes-issues__11379/`](../QubesOS__qubes-issues__11379/).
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

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra, other steps as in the tables above.

Written with AI assistance.
