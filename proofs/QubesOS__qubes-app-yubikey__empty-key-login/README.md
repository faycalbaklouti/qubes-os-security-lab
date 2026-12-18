# qubes-app-yubikey: yk-auth accepts logins when the key file is empty or invalid

In dom0, the YubiKey check let a login through without any token when the key file was still the shipped comment-only file, or when it held a key that isn't valid hex. The NitroKey3 path did the same for an invalid secret when the USB qube printed `00000000`. The 4-line patch denies those cases. Valid setups still work. The test drove the check through a dedicated PAM service, with stand-ins for the token in a qube. The runs were on Qubes OS 4.3.2 on physical hardware, and the full log is [`run.log`](run.log).

The fix is [QubesOS/qubes-app-yubikey#25](https://github.com/QubesOS/qubes-app-yubikey/pull/25), opened on 12 December 2026, and its description links this page. The patch tested here is upstream `da8f9e3` plus `f4dd1e1`.

## Result

The key file is `yk-secret-key.hex`, and the NitroKey secret is `nk-hotp-secret`. No token was present unless the case says so.

| Case | 1.3.1 shipped | Patched |
|---|---|---|
| Y1 shipped key file | granted | denied |
| Y2 key `abc` | granted | denied |
| Y3 key `0xINVALIDHEX` | granted | denied |
| Y4 shipped key file, `login-pass` set, right password | granted | denied |
| Y5/Y6 valid key + token (also `AA BB CC` form) | granted | granted |
| Y7 valid key, no token | denied | denied |
| Y8/Y9 valid key + token + `login-pass`, right / wrong password | granted / denied | granted / denied |
| N1 invalid NitroKey secret, USB qube prints `00000000` | granted | denied |
| N2 invalid NitroKey secret, no reply | denied | denied |
| N3/N4 valid NitroKey secret, right OTP (dom0 counter 1 -> 2) | granted | granted |
| N5 valid NitroKey secret, wrong OTP | denied | denied |

`echo -n anything | /usr/bin/yk-auth` with the shipped key file exits 0 with 1.3.1 and exits 1 with the patch.

Both packages were removed afterwards, and the test PAM service and `/etc/qubes/yk-keys` were deleted. The end of the log shows that `rpm -qa` and the `/etc/pam.d` checksums matched their pre-test values.

## Environment

- Qubes OS 4.3.2 on physical hardware, Xen 4.19.6, dom0 kernel 6.18.64-1, qubes-core-dom0 4.3.53, PAM 1.6.1 and OpenSSL 3.2.6, all recorded in `run.log`.
- KSM was off in dom0 (`/sys/kernel/mm/ksm/run` = 0). Nothing in this test depends on timing or memory accounting.

The two packages:

- Before: the shipped `qubes-yubikey-dom0-1.3.1-1.fc41.noarch.rpm` from `yum.qubes-os.org/r4.3/current`. It was installed with its signature checked, with the key `1c3d9b627f3fada4`.
- Its `/usr/bin/yk-auth` has the sha256 `890efd49...`. A build of `da8f9e3` with the package's spec gives the same file.
- After: `qubes-yubikey-dom0-1.3.1-1.e2epatched.fc41`, built from `f4dd1e1`. The build used `rpm_spec/qubes-yubikey-dom0.spec.in`, and `dnf` installed it over the shipped package.
- Its `/usr/bin/yk-auth` has the sha256 `abef54af...`.

### PAM

The dedicated PAM service contained:

- `auth include yubikey`
- `auth required pam_deny.so`
- `account required pam_permit.so`

`pamtester 0.1.2` exercised it. The PAM files `system-auth` and `login` were not touched. Neither were `lightdm` and the screen locker.

### Token qube

The token qube is a throwaway Fedora 44 qube, named in `/etc/qubes/yk-keys/vm`. No physical YubiKey or NitroKey was used. Instead, [`usb-qube-standin-setup.sh`](usb-qube-standin-setup.sh) installs two stand-ins in that qube. dom0's `yk-auth` talks to them through `qvm-run`:

- a `ykchalresp` stand-in, which answers the HMAC-SHA1 of the challenge with the test key, or an error when "unplugged";
- a `nitropy` stand-in, which answers an 8-digit HOTP-SHA256, or a fixed reply.

## Files

- [`run.sh`](run.sh): the whole test, with install, cases, swap and restore. It runs in dom0 as root under `flock /root/e2e/LOCK`.
- [`run.log`](run.log): its output.
- [`usb-qube-standin-setup.sh`](usb-qube-standin-setup.sh): the token stand-ins in the USB-role qube.
- [`patch/0001-yk-auth-refuse-login-when-the-key-cannot-be-used.patch`](patch/0001-yk-auth-refuse-login-when-the-key-cannot-be-used.patch): the patch exactly as tested, for `git am`.
- [`traces.md`](traces.md): the full traces of the runs, as quoted in the submission.

[`setup-attempts/`](setup-attempts/) contains two runs with setup errors. The first added the qube name to the shipped `vm` file instead of replacing `sys-usb`. The second had a `ykchalresp` stand-in that needed `openssl`, which the qube doesn't have. In both, the cases with a valid token failed with both builds. Logins without a token succeeded in the same cases as in the final run.

<!-- models: QubesOS/qubes-app-yubikey#25 -->
## Models used for each step of QubesOS/qubes-app-yubikey#25

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB: no lane or judge-queue record names the finder) |
| verification | end-to-end run of 12 Dec on real Qubes OS 4.3.2 hardware: Claude Fable 5.2 per RESUBMIT-ATTRIB (tracker advisory 41-MEDIUM review field, document evidence), run by the K1a lane; this lane re-checked the unchanged tree (proof patch gives tree 3e48ad9f) and shellcheck with Claude Opus 5.5 |
| code | Claude Opus 5.5 wrote commit 429312ef (12 Dec, session K1a-sub ses_d95900172ffeSdqiebyM0cr8uA, DEEP-ATTRIB transcript evidence); kept unchanged |
| review | earlier reviews: unknown (RESUBMIT-ATTRIB: no pre-posting review recorded), this lane: plan round 1 by GPT 6.3 Astra (5 blocking, answered); shape round 2 on tree 3e48ad9f by GPT 6.3 Astra (ship); prose rounds 1 and 2 under -body, cuts and reader by GPT 6.3 Astra (clean) |
| text | PR body by Claude Opus 5.5 through prose_writer.py (clean context, MODEL.txt claude-opus-5-5); cuts by GPT 6.3 Astra in two rounds; FACTS.md, disclosure sentence and the four recorded post-cut changes by this lane (Claude Opus 5.5) |
| kind judgement | [bug:mid]: SEC-KIND-SWEEP-20261214 (GPT 6.3 Astra with Gemini 4 Neon fallback) and SEC-KIND-XFAM (Claude Opus 5.5) both 'stays bug'; re-checked by Claude Opus 5.5 in this lane's plan round with GPT 6.3 Astra as critic |
<!-- /models: QubesOS/qubes-app-yubikey#25 -->

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra, other steps as in the table above.

Written with AI assistance.
