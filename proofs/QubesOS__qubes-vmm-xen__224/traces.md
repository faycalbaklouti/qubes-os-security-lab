<details><summary>Before: stock xen-libs 4.19.6-7 (nested lab)</summary>

```
== 2026-12-12T12:01:43Z nested lab dom0 6.18.64-1.qubes.fc41.x86_64 xen 4.19.6 KSM at L0: on (nested lab)
-- stock xen-libs: xen-libs-4.19.6-7.fc41.x86_64 libxenvchan eb8a9241544ec895
   normal calls: call1:ok call2:ok call3:ok | 5 MB through dom0 -> qube: 5000000
   failing grant sharing, env 'none', 3 runs, exit codes: 125 125 125  (125 = clean failure, 139 = SIGSEGV)
   failing grant sharing, env 'MALLOC_PERTURB_=165', 3 runs, exit codes: 139 139 139  (125 = clean failure, 139 = SIGSEGV)
   normal calls afterwards: call1:ok call2:ok call3:ok | 5 MB through dom0 -> qube: 5000000
```

</details>

<details><summary>After: xen-libs with this patch</summary>

```
-- PR xen-libs: xen-libs-4.19.6-7.fc41.l3pr224.x86_64 libxenvchan 94d89e08e644754d
   normal calls: call1:2026-12-12 12:09:01.680 qrexec-client[32751]: vchan_timeout.c:46:qubes_wait_for_vchan_connection_with_timeout: vchan connection timeout
2026-12-12 12:09:01.681 qrexec-client[32751]: qrexec-client.c:408:main: qrexec connection timeout call2:ok call3:ok | 5 MB through dom0 -> qube: 5000000
   failing grant sharing, env 'none', 3 runs, exit codes: 125 125 125  (125 = clean failure, 139 = SIGSEGV)
   failing grant sharing, env 'MALLOC_PERTURB_=165', 3 runs, exit codes: 125 125 125  (125 = clean failure, 139 = SIGSEGV)
   normal calls afterwards: call1:ok call2:ok call3:ok | 5 MB through dom0 -> qube: 5000000
xen-libs-2001:4.19.6-7.fc41.l3pr224   
-- restored: xen-libs-4.19.6-7.fc41.x86_64 libxenvchan eb8a9241544ec895
rpm -V xen-libs: clean
== done 2026-12-12T12:11:22Z
```

</details>

<details><summary>Bare-metal attempt (stock part only; the PR library was not installed there)</summary>

```
== 2026-12-12T11:04:28Z dom0 6.18.64-1.qubes.fc41.x86_64 xen 4.19.6
-- stock xen-libs: xen-libs-4.19.6-7.fc41.x86_64 libxenvchan eb8a9241544ec895
   normal qvm-run: ok
   qrexec-client with grant sharing failing, env 'none': exit=125; output: gntshr: error: ioctl failed: Inappropriate ioctl for device 2026-12-12 11:04:29.471 qrexec-client[801277]: qrexec-client.c:401:main: Failed to start data vchan server 
   qrexec-client with grant sharing failing, env 'MALLOC_PERTURB_=165': exit=139 (signal 11); output: gntshr: error: ioctl failed: Inappropriate ioctl for device timeout: the monitored command dumped core 
   normal qvm-run afterwards: ok
	xen-libs = 2001:4.19.6-7.fc41 is needed by (installed) python3-xen-2001:4.19.6-7.fc41.x86_64
	xen-libs = 2001:4.19.6-7.fc41 is needed by (installed) xen-runtime-2001:4.19.6-7.fc41.x86_64
-- PR xen-libs (4.19.6-7 + patch 0640 = PR's 0630): xen-libs-4.19.6-7.fc41.x86_64 libxenvchan eb8a9241544ec895
   normal qvm-run: ok
   qrexec-client with grant sharing failing, env 'none': exit=125; output: gntshr: error: ioctl failed: Inappropriate ioctl for device 2026-12-12 11:04:31.743 qrexec-client[801523]: qrexec-client.c:401:main: Failed to start data vchan server 
   qrexec-client with grant sharing failing, env 'MALLOC_PERTURB_=165': exit=139 (signal 11); output: gntshr: error: ioctl failed: Inappropriate ioctl for device timeout: the monitored command dumped core 
gntshr: error: ioctl failed: No space left on device
2026-12-12 11:04:32.413 qrexec-client[801773]: qrexec-client.c:401:main: Failed to start data vchan server
   normal qvm-run afterwards: 
Preparing...                          ########################################
	package xen-libs-2001:4.19.6-7.fc41.x86_64 is already installed
-- restored: xen-libs-4.19.6-7.fc41.x86_64 libxenvchan eb8a9241544ec895
rpm -V xen-libs: clean
== done 2026-12-12T11:04:51Z
```

</details>

<details><summary>Unit tests / CI on the PR head (GitHub checks)</summary>

```
PR QubesOS/qubes-vmm-xen#224 head dcfefe003d03213ad9b07398bd94eebd921cbf50
status     success    policy/qubesos/code-signing  https://www.qubes-os.org/doc/code-signing/
status     pending    policy/qubesos/maintainer-tag  
status     success    continuous-integration/pullrequest  https://gitlab.com/QubesOS/qubes-vmm-xen/-/pipelines/3180196614
```

</details>
