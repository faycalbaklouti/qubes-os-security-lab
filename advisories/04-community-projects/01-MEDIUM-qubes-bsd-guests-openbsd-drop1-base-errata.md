# OpenBSD 8.0 template for Qubes OS, tester drops 1 and 2: nothing prompts the template's first update, so its qubes run without OpenBSD's security patches

A malicious net qube can attempt to exploit a known buffer overflow in the DNS resolver of qubes made from tester drops 1 and 2 of the community OpenBSD template. Like any newly installed template, this one is meant to be updated after the install. Its tester guide says that OpenBSD's errata come through `syspatch` in the template, and until that first update its qubes have the bug. With the default settings of dom0, the update check of the template doesn't start, so dom0 never records pending updates. The dom0 code suggests that its update tools then don't point the user to the template. The audit didn't check that on screen.

Both drops ship a libc without OpenBSD's fix for that bug. The net qube supplies the DNS replies that the resolver parses, and Qubes OS treats a net qube as untrusted. In drop 1 the template's update service installed the fix in both live tests, and qubes made from the template will get the patched library when they restart. The audit did not disassemble the libc that the update installed. Drop 2 was installed and started live, and it offered the same fix. Its update service was not run. No exploit was written or run.

The resolver is one case of a wider gap. Neither image records any of the 35 patches that OpenBSD had published for 8.0 by 14 December 2026. The release notes of both list OpenBSD as "8.0, errata up to 035". By the build record of the kernel package, that level holds for the Xen kernel only. Three static helper programs of the GUI agent keep their own copy of library code even after the update.

The template is a test release of the community project [`Nio692001/qubes-bsd-guests`](https://github.com/Nio692001/qubes-bsd-guests/releases) and is not part of Qubes OS. This page is not a Qubes security bulletin. The missing patches are OpenBSD's own public errata, and no new vulnerability is claimed. The audit reported this to the project as [Nio692001/qubes-bsd-guests#1](https://github.com/Nio692001/qubes-bsd-guests/issues/1) on 15 December 2026.

| | |
|---|---|
| Tag | `[sec:mid]` |
| Affected | `qubes-template-openbsd-8-8.0.1-1` (drop 1) and `qubes-template-openbsd-8-8.0.2-1` (drop 2), the two packages the project has released |
| Source | release `openbsd-drop1`, commit `2394eb61`; release `openbsd-drop2`, commit `7824c4da` |
| Checked | drop 1 live on Qubes OS 4.3.2 on 14 December 2026; drop 2 from its image and source, and live on Qubes OS 4.3.2, on 15 December 2026 |
| Fix | None in the project as of 16 December 2026. Reported in the project's [issue 1](https://github.com/Nio692001/qubes-bsd-guests/issues/1). In drop 1 the template's update service installed the patches. |

## On what grounds this is a security issue

| Ground | |
|---|---|
| Attacker | A malicious net qube, or whoever can answer or spoof the DNS replies that reach the OpenBSD qube through it. |
| Boundary | The net qube supplies the DNS replies that the resolver inside the OpenBSD qube parses. Qubes OS treats a net qube as untrusted. |
| Precondition | An OpenBSD qube from either drop whose template has not been updated since its install. The tester guide leaves the template in that state, because none of its numbered steps runs `syspatch`. With the default settings in dom0, the automatic update check did not start in drop 1 or in drop 2, so the update flag that dom0 keeps for the template stayed unset. |
| Shown | In the drop 1 template `syspatch -l` listed no installed patch and `syspatch -c` 35 missing ones. The libc of both images compares a name length against `0x402` where OpenBSD's patched libc uses `0x100`, and OpenBSD describes erratum 015 as the fix for a buffer overflow in the resolver. In drop 1 the update service installed all 35 patches, in two tests. |
| Shown in drop 2 | The running drop 2 template listed no installed patches, and its update service was not run. `syspatch -c` offered 17, among them the nine patches outside the kernel. The [proof page](../../proofs/Nio692001__qubes-bsd-guests__openbsd-base-errata/README.md#the-missing-userland-errata) says why drop 2 offered fewer than the 35 of drop 1. |
| Not shown | No exploit was written or run, and what the overflow allows was not analyzed. No effect on dom0 or on other qubes was shown or is claimed. |

In both drops the automatic check [did not start](../../proofs/Nio692001__qubes-bsd-guests__openbsd-drop1-update-check/README.md) with dom0's default settings. That is a separate bug, and it is why dom0 showed no pending update for the template.

## What is missing

OpenBSD's errata list for 8.0 had 35 entries on 14 December 2026. The build record of the kernel package names the 26 kernel errata, and the audit did not check the kernel binary against that record. The other nine change files outside the kernel:

| Erratum | OpenBSD's label, and its description shortened |
|---|---|
| `002_nsd` | Security. Fixes for nsd(8), which is not started in the template. |
| `005_dbupdate` | Security. An updated certificate bundle and the dbupdate tool. |
| `006_isakmpd` | Reliability. An isakmpd(8) crash. The daemon is not started in the template. |
| `007_xlibs` | Security. X client libraries, 17 CVEs. |
| `010_xserver` | Security. X server: Resources, Test and Xv extensions, EDID parsing. |
| `011_zlib` | Security. Out-of-bounds reads and writes in zlib. |
| `013_libressl` | Reliability. An out-of-bounds read during TLS 1.2 renegotiation. |
| `015_libcasr` | Security. "Fix a buffer overflow in the libc stub DNS resolver." |
| `020_xfontlibs` | Security. X server font and encoding libraries. |

In drop 1, `syspatch -c` listed all nine as missing, and the update installed them. In a running drop 2 template it offered all nine too. For drop 2, each regular file in the nine archives was also compared with the image. Of 66 files, none equals the copy in the archive. 48 differ, and 18 are not in the image: nine patch signature files under `/var/syspatch`, six static libraries, two manual pages and the `dbupdate` program. A different hash rules out an identical copy of the file in the archive, but it does not show which change is missing. For the resolver and for zlib the disassembly shows the unpatched code itself.

Qubes made from the template before its update inherit these files. The grounds above rest on the resolver only. For the X and zlib fixes the audit named no program that takes data from another qube or from the network.

## Am I affected?

In dom0, with the template installed under its default name:

```sh
qvm-run -p -u root openbsd-8 'echo "installed patches: $(syspatch -l | wc -l)"'
```

It prints `installed patches:` and a count. `0` means that `syspatch` records no installed patch. A drop 1 template that was updated on 14 December 2026 printed `35`.

## Workaround

The second run used these steps on drop 1, on a virtualized Qubes OS 4.3.2 system, up to the check of the result. The first run, on another virtualized system, ran the same update service without the waiting step. The four update scripts of drop 2 differ from drop 1 in one comment line each ([log](../../proofs/Nio692001__qubes-bsd-guests__openbsd-drop2-image-check/logs/drop2-03-source-check.log)), so they will probably behave the same, but drop 2 was not updated. In a drop 2 template, `syspatch -c` from a root login shell reached OpenBSD's mirror through the updates proxy ([log](../../proofs/Nio692001__qubes-bsd-guests__openbsd-base-errata/logs/drop2-template-checks.log)).

Start the template in dom0, if it is not running yet:

```sh
qvm-start openbsd-8
```

Then wait until the template has its updates proxy and the kernel relink is no longer running. OpenBSD relinks its kernel in the background after every boot, and `syspatch` refuses to run during that time. This check prints both states:

```sh
qvm-run -p -u root openbsd-8 '. /usr/local/libexec/qubes/qubes-update-env; echo "proxy_ready=$QUBES_UPDATES_PROXY reorder_running=$(pgrep -f reorder_kernel >/dev/null 2>&1 && echo yes || echo no)"'
```

Repeat the check until it shows a proxy address and `reorder_running=no`. In the second run it printed `proxy_ready=http://127.0.0.1:8082 reorder_running=no`. Right after boot the proxy setting was still empty, and `syspatch -c` could not resolve the name of the OpenBSD mirror ([log](../../proofs/Nio692001__qubes-bsd-guests__openbsd-drop1-base-errata/logs/second-run-03-update-right-after-boot.log)).

Then run the template's update service once. It runs `syspatch` and `pkg_add -u` through the updates proxy:

```sh
qvm-run -p -u root openbsd-8 /etc/qubes-rpc/qubes.InstallUpdatesGUI
```

Started right after boot, the service failed with `cannot apply patches while reorder_kernel is running` and exit code 24. If that happens, wait and run it again.

The update took 113 seconds in one run and 565 seconds on a busier host. Its last two lines are `updated` and `Done.` Two earlier lines of its output look like errors and are harmless here. They concern the stock kernel `/bsd`, and the qube boots the Xen kernel:

```text
Relinking to create unique kernel... failed!
!!! "/usr/libexec/reorder_kernel" must be run manually to install the new kernel
```

Then run the two commands under [Verify](#verify) while the template is still running.

Last, shut the template down and restart the qubes made from it. A qube takes its root volume from the template when it starts.

The release notes of drop 2 tell drop 1 testers to run `qvm-template upgrade openbsd-8`. The [template post-processing code](https://github.com/QubesOS/qubes-core-admin-client/blob/v4.3.36/qubesadmin/tools/qvm_template_postprocess.py#L281-L314) in dom0 imports the root image of the new package into the root volume of an existing template too. So the upgrade would replace the updated root image with the unpatched drop 2 image. Run the update service again after the upgrade. The upgrade itself was not tested.

The source of both drops shows that the Qubes update tool in dom0 reaches the same update program through a [wrapper script](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/openbsd/agent/qubes-vm-agent/files/usr/local/libexec/qubes/vmupdate-python3). That path was not tested. The tool also has no reason to pick the template by itself while dom0's update flag for it stays unset.

## Verify

```sh
qvm-run -p -u root openbsd-8 'echo "installed patches: $(syspatch -l | wc -l)"'
qvm-run -p -u root openbsd-8 '. /usr/local/libexec/qubes/qubes-update-env; syspatch -c; echo "check exit code: $?"'
```

The second command is the one that decides. It prints no patch name and then `check exit code: 0` when `syspatch` reports no outstanding patch. An error message or another exit code means that the check itself failed, and the patch state is then unknown. The first command printed `35` on drop 1 after its update. Drop 2 was not updated, so its count after an update is not known.

## What the update does not change

Three helper programs of the GUI agent are linked statically, so each carries its own copy of library code:

- `qubes-img-rgba`, the image converter behind the `qubes.GetImageRGBA` service
- `qubes-set-monitor-layout`
- `qgui-xwin`

In drop 1 all three had the same SHA-256 before and after the update. The first two contain the resolver function with the old bound. In the image converter, the compared parts of two zlib functions match the unpatched library and differ from the patched one. In drop 2 the image converter and `qgui-xwin` are byte for byte the drop 1 files, and `qubes-set-monitor-layout` is a new build that still has the old bound.

No saved log shows whether the helpers contain unpatched X library code. The third helper is stripped and was not examined. No attack through the helpers is claimed. They change only with a new GUI agent package from the project.

## How it was shown

Drop 1 right after install, and again after its update service ran, on the second virtualized system ([log](../../proofs/Nio692001__qubes-bsd-guests__openbsd-drop1-base-errata/logs/second-run-05-full-update.log)):

| Check | As shipped | After the update |
|---|---|---|
| installed patches, `syspatch -l` | 0 | 35 |
| missing patches, `syspatch -c` | 35 | none |
| SHA-256 of zlib | `2e31a936` | `4ec3a37d` |
| SHA-256 of the image converter | `ec53fe3e` | `ec53fe3e` |

The hashes are cut to their first eight digits here. The log has them in full.

OpenBSD's patch for erratum 015 changes one bound in the function that copies a name out of a DNS reply. The shipped libc beside the libc in OpenBSD's patch archive for erratum 015 ([log](../../proofs/Nio692001__qubes-bsd-guests__openbsd-drop1-base-errata/logs/second-run-02-file-comparison.log)):

```text
$ objdump -d --disassemble=unpack_dname ./work/bins/img-libc.so.104.0 | grep -E '0x402|0x401|0x100'
   a5269:	41 b9 01 04 00 00    	mov    $0x401,%r9d
   a5397:	49 81 f8 02 04 00 00 	cmp    $0x402,%r8
[rc=0]
$ objdump -d --disassemble=unpack_dname ./work/sp-ext/syspatch80-015_libcasr/usr/lib/libc.so.104.0 | grep -E '0x402|0x401|0x100'
   a5269:	41 b9 01 04 00 00    	mov    $0x401,%r9d
   a5397:	49 81 f8 00 01 00 00 	cmp    $0x100,%r8
[rc=0]
```

The `cmp` line is the bound. It is `0x402` in the shipped file and `0x100` in the patched one.

Both images show the same state when they are read without booting. `/var/syspatch` is empty, and the 785 regular files in the base program and library directories are dated 7 October 2026. The drop 2 libc has the same hash as the drop 1 libc and the same `cmp` line. A bare-metal Qubes OS 4.3.2 system showed no installed patch in drop 1 either. A drop 2 template, installed and started on Qubes OS 4.3.2 in a KVM virtual machine, showed none as well. The [drop 1 proof folder](../../proofs/Nio692001__qubes-bsd-guests__openbsd-drop1-base-errata/README.md) says which log shows which claim, and the [drop 2 proof folder](../../proofs/Nio692001__qubes-bsd-guests__openbsd-drop2-image-check/README.md) holds the image and archive comparison. The [proof folder of the report](../../proofs/Nio692001__qubes-bsd-guests__openbsd-base-errata/README.md) has the live drop 2 logs.

## Fix state

The project had not fixed this on 16 December 2026, when its `main` branch was still at the drop 2 commit. The release notes of drop 2 again list OpenBSD as "8.0, errata up to 035", its image build recipe has no `syspatch` line at either tag, and its image has the same unpatched files. The project asks for private security reports through GitHub's "Report a vulnerability" form, and that form was switched off for the repository when the audit checked on 14 and 15 December 2026. So the audit reported the issue in public, as [Nio692001/qubes-bsd-guests#1](https://github.com/Nio692001/qubes-bsd-guests/issues/1), on 15 December 2026. It had no reply on 18 December 2026.

On 17 December 2026 the project published tester drop 2.2 ([commit `59a7bd8d3d`](https://github.com/Nio692001/qubes-bsd-guests/commit/59a7bd8d3d)). Its README still lists OpenBSD as "8.0, errata up to 035", its image build recipe has no `syspatch` line, and its tester guide still leaves `syspatch` to the user in the template. The audit didn't install drop 2.2.

Three separate changes would address this. None of them was built or tested here.

1. Install the base patches with `syspatch` when the image is built, so that the image ships with them installed and recorded.
2. Rebuild the three static helpers against the patched libraries.
3. Start the update check when dom0 sets no service key, as Linux qubes other than disposables do.

Until a drop ships with the patches, the release notes should say that 035 is the level of the kernel. The tester guide of both drops says that OpenBSD errata come through `syspatch` in the template, but none of its steps runs it. The guide should put the update first after the install. One of its [known issues](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/docs/TESTER-GUIDE.md#L85) says that X "and its libraries are only updated with a new template package". That line is out of date, because `syspatch` installed the three X errata in both drop 1 runs.

## Limits

The patch state of drop 1 was read from the image and observed live in three places. Two were Qubes OS 4.3.2 systems inside KVM virtual machines, where KSM was on at the KVM host, so their timing figures are not representative. The third was bare-metal Qubes OS 4.3.2 with KSM off, where a boot of the template took 25 seconds.

The update ran on the two virtualized systems only, because qubes on the bare-metal host have no network. The libc comparison is between the shipped file and OpenBSD's archive. The check inside the qube returned no disassembly, so the audit did not see the bound in the libc that the update installed.

Drop 2 was read from its package and source on a Linux host. Two later runs installed and started it on Qubes OS 4.3.2 in KVM virtual machines, with KSM on at the KVM hosts. Its update service was not run.

The other results are in the audit notes for [drop 1](../../docs/audits/openbsd-drop1-2026-12-14.md) and for the [live drop 2 runs](../../docs/audits/exp-u66-2026-12-15.md).

Models used: finding by Claude Fable 5.2, verification by Gemini 4 Neon, drop 2 check by Claude Fable 5.1 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5, drop 2 live runs by Gemini 4 Neon and Claude Opus 5.5, update for those runs and the report by Claude Opus 5.5 with review by GPT 6.3 Astra.

Written with AI assistance.
