# Traces for QubesOS/qubes-core-agent-windows#20

Each fold is the complete output of one run in dom0, as the PR body carries them.

<details><summary>Before: stock Qubes Windows Tools 4.3.0</summary>

```
$ bash run-pr20.sh stock3
=== pr20 stock3 2026-12-15T13:37:37Z dom0 boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd
killed test processes and removed markers
open-url.exe sha256: d7932fa1e25a7541a1ec841e10b2bd3835becc37c4e66ca18c83adb37f3cfd42 ver=<public-ip>
vm-file-editor.exe sha256: b697880d6a25251223b3c21157140e17d46c33d9af97437184f24a3bec2759ca ver=<public-ip>
--- e2e-rcaw-mgmt: qvm-open-in-vm e2e-rcaw-win https://www.qubes-os.org/ (normal use)
   qvm-open-in-vm exit code: 0 after 356 ms
msedge.exe          pid=4056   started=13:37:52 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=3656   started=13:37:52 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=6400   started=13:37:53 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=5148   started=13:37:53 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=9088   started=13:37:53 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=3532   started=13:37:53 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=4188   started=13:37:53 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 01 https URL + LF (30 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / d o c / \n )
   qrexec-client-vm exit code: 0 after 207 ms
msedge.exe          pid=7824   started=13:37:59 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=9016   started=13:37:59 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=4160   started=13:37:59 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=8248   started=13:37:59 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=8292   started=13:37:59 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=8484   started=13:38:00 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=6936   started=13:38:00 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 02 http URL, no line end (19 bytes, first bytes:  h t t p : / / e x a m p l e . c  o m / )
   qrexec-client-vm exit code: 0 after 220 ms
msedge.exe          pid=1776   started=13:38:06 title='example.com - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument http://exampl
msedge.exe          pid=2836   started=13:38:06 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=6648   started=13:38:07 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=8300   started=13:38:07 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=3892   started=13:38:07 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=2652   started=13:38:07 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=1532   started=13:38:07 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 03 ftp URL + CRLF (28 bytes, first bytes:  f t p : / / f t p . e x a m p l  e . c o m / p u b / \r \n )
   qrexec-client-vm exit code: 0 after 198 ms
msedge.exe          pid=8472   started=13:38:13 title='New tab - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument ftp://ftp.example
msedge.exe          pid=2648   started=13:38:13 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=2976   started=13:38:13 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=8456   started=13:38:13 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=3192   started=13:38:14 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=4044   started=13:38:16 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
msedge.exe          pid=2988   started=13:38:16 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 04 uppercase scheme + LF (31 bytes, first bytes:  H T T P S : / / W W W . Q U B E  S - O S . O R G / N E W S / \n )
   qrexec-client-vm exit code: 0 after 209 ms
msedge.exe          pid=7520   started=13:38:20 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=1276   started=13:38:20 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=5900   started=13:38:21 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=1724   started=13:38:21 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=9200   started=13:38:21 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=4260   started=13:38:21 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=8168   started=13:38:21 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 05 two lines, the second a local path (61 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / i n t r o / \n )
   qrexec-client-vm exit code: 0 after 216 ms
msedge.exe          pid=5524   started=13:38:28 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=6604   started=13:38:28 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=792    started=13:38:28 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=6608   started=13:38:28 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=2640   started=13:38:28 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=4068   started=13:38:28 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=1356   started=13:38:28 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 06 4096-byte https URL + LF (4097 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / a a a a a a a )
   qrexec-client-vm exit code: 0 after 206 ms
msedge.exe          pid=7620   started=13:38:35 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=7500   started=13:38:35 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=4124   started=13:38:35 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=8216   started=13:38:35 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=3060   started=13:38:35 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=3548   started=13:38:35 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=3824   started=13:38:35 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 07 4096-byte https URL + CRLF (4098 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / a a a a a a a )
   qrexec-client-vm exit code: 0 after 214 ms
msedge.exe          pid=8784   started=13:38:41 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=5472   started=13:38:42 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=2372   started=13:38:42 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=7792   started=13:38:42 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=3536   started=13:38:42 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=7576   started=13:38:42 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=5148   started=13:38:42 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 08 empty request (0 bytes, first bytes: )
[20261215.133848.824-6648-E] wWinMain: empty request
   qrexec-client-vm exit code: 87 after 54 ms
killed test processes and removed markers
-- 09 LF only (1 bytes, first bytes:  \n )
[20261215.133855.558-7644-E] wWinMain: ShellExecute failed failed with error 0x2: The system cannot find the file specified.

   qrexec-client-vm exit code: 2 after 73 ms
killed test processes and removed markers
-- 10 4097-byte https URL + LF (4098 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / a a a a a a a )
   qrexec-client-vm exit code: 0 after 205 ms
msedge.exe          pid=2728   started=13:39:02 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=9164   started=13:39:02 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=8316   started=13:39:02 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=8000   started=13:39:02 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=8600   started=13:39:02 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=1352   started=13:39:02 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=6588   started=13:39:02 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 11 4096-byte https URL + bare CR at EOF (4097 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / a a a a a a a )
   qrexec-client-vm exit code: 0 after 208 ms
msedge.exe          pid=6320   started=13:39:09 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=3872   started=13:39:09 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=3800   started=13:39:09 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=6416   started=13:39:09 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=8844   started=13:39:09 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=3892   started=13:39:09 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=1684   started=13:39:09 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 12 https URL + bare CR at EOF (27 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / a \r )
   qrexec-client-vm exit code: 0 after 210 ms
msedge.exe          pid=7324   started=13:39:16 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=4400   started=13:39:16 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=6932   started=13:39:16 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=1612   started=13:39:16 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=8464   started=13:39:16 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=7320   started=13:39:16 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=7520   started=13:39:17 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 13 https URL, NUL, local path (54 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / \0 C : \ W i n )
   qrexec-client-vm exit code: 0 after 218 ms
msedge.exe          pid=5472   started=13:39:23 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=5784   started=13:39:23 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=3384   started=13:39:23 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=2240   started=13:39:23 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=4508   started=13:39:23 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=5104   started=13:39:23 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=7504   started=13:39:23 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 14 https URL with a bare CR (29 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / a \r b \n )
   qrexec-client-vm exit code: 0 after 216 ms
msedge.exe          pid=8640   started=13:39:30 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=1988   started=13:39:30 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=9004   started=13:39:30 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=1776   started=13:39:30 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=3176   started=13:39:30 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=4548   started=13:39:30 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=4980   started=13:39:30 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 15 https URL + quote + extra argument + NUL (40 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / " - - n e w )
   qrexec-client-vm exit code: 0 after 216 ms
msedge.exe          pid=8784   started=13:39:37 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=8420   started=13:39:37 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=8808   started=13:39:37 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=4516   started=13:39:37 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=4032   started=13:39:37 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=1308   started=13:39:37 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=6164   started=13:39:39 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 16 https URL with a space (29 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / a b \n )
   qrexec-client-vm exit code: 0 after 337 ms
msedge.exe          pid=6580   started=13:39:44 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=3864   started=13:39:44 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=3664   started=13:39:44 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=2772   started=13:39:44 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=1200   started=13:39:44 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=3256   started=13:39:44 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=9108   started=13:39:44 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 17 https URL with a backslash (29 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / a \ b \n )
   qrexec-client-vm exit code: 0 after 203 ms
msedge.exe          pid=8436   started=13:39:51 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=8684   started=13:39:51 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=9172   started=13:39:51 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=4060   started=13:39:51 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=4700   started=13:39:51 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=2276   started=13:39:51 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=7532   started=13:39:52 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 18 https URL with non-ASCII bytes (28 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / 303 251 \n )
   qrexec-client-vm exit code: 0 after 209 ms
msedge.exe          pid=6756   started=13:39:58 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=2612   started=13:39:58 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=1348   started=13:39:58 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=3360   started=13:39:58 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=6212   started=13:39:58 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=4992   started=13:39:58 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=6400   started=13:39:59 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 19 file:// URL of calc.exe (36 bytes, first bytes:  f i l e : / / / C : / W i n d o  w s / S y s t e m 3 2 / c a l c )
   qrexec-client-vm exit code: 0 after 702 ms
CalculatorApp.exe   pid=3772   started=13:40:06 title='Calculator' cmdline="C:\Program Files\WindowsApps\Microsoft.WindowsCalculator_11.2311.0.0_x64__8wekyb3d8bbwe\CalculatorApp.exe" -ServerName:App.A
killed test processes and removed markers
-- 20 file:// URL of calc.exe + NUL (37 bytes, first bytes:  f i l e : / / / C : / W i n d o  w s / S y s t e m 3 2 / c a l c )
   qrexec-client-vm exit code: 0 after 295 ms
CalculatorApp.exe   pid=7944   started=13:40:13 title='Calculator' cmdline="C:\Program Files\WindowsApps\Microsoft.WindowsCalculator_11.2311.0.0_x64__8wekyb3d8bbwe\CalculatorApp.exe" -ServerName:App.A
killed test processes and removed markers
-- 21 local path of calc.exe + NUL (29 bytes, first bytes:  C : \ W i n d o w s \ S y s t e  m 3 2 \ c a l c . e x e \0 )
   qrexec-client-vm exit code: 0 after 89 ms
CalculatorApp.exe   pid=2656   started=13:40:20 title='Calculator' cmdline="C:\Program Files\WindowsApps\Microsoft.WindowsCalculator_11.2311.0.0_x64__8wekyb3d8bbwe\CalculatorApp.exe" -ServerName:App.A
killed test processes and removed markers
-- 22 local path of cmd.exe + NUL (28 bytes, first bytes:  C : \ W i n d o w s \ S y s t e  m 3 2 \ c m d . e x e \0 )
   qrexec-client-vm exit code: 0 after 90 ms
cmd.exe             pid=1612   started=13:40:26 title='' cmdline="C:\Windows\System32\cmd.exe" 
WindowsTerminal.exe pid=2704   started=13:40:27 title='Administrator: C:\Windows\System32\cmd.exe' cmdline="C:\Program Files\WindowsApps\Microsoft.WindowsTerminal_1.18.10301.0_x64__8wekyb3d8bbwe\Windo
killed test processes and removed markers
--- the qube still answers: 2
/root/e2e/RESUBMIT-CODE-core-agent-windows/runs/pr20-stock3/screen.png (1024, 768) colours(64x48): 206
=== done 2026-12-15T13:48:01Z
```

</details>

<details><summary>After: this commit</summary>

```
$ bash run-pr20.sh patched3
=== pr20 patched3 2026-12-15T13:48:03Z dom0 boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd
killed test processes and removed markers
open-url.exe sha256: 0565403a57af033b8a05dd901f37a3d894aeb94c2d6ecc7d947e34d46d9a3bcb ver=<public-ip>
vm-file-editor.exe sha256: b697880d6a25251223b3c21157140e17d46c33d9af97437184f24a3bec2759ca ver=<public-ip>
--- e2e-rcaw-mgmt: qvm-open-in-vm e2e-rcaw-win https://www.qubes-os.org/ (normal use)
   qvm-open-in-vm exit code: 0 after 462 ms
msedge.exe          pid=5364   started=13:48:13 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=4588   started=13:48:13 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=5984   started=13:48:13 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=8892   started=13:48:13 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=2528   started=13:48:13 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=7868   started=13:48:13 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=1992   started=13:48:14 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 01 https URL + LF (30 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / d o c / \n )
   qrexec-client-vm exit code: 0 after 212 ms
msedge.exe          pid=4056   started=13:48:20 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=2148   started=13:48:20 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=4536   started=13:48:20 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=8148   started=13:48:20 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=2304   started=13:48:20 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=8636   started=13:48:20 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=6164   started=13:48:21 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 02 http URL, no line end (19 bytes, first bytes:  h t t p : / / e x a m p l e . c  o m / )
   qrexec-client-vm exit code: 0 after 210 ms
msedge.exe          pid=3428   started=13:48:27 title='example.com - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument http://exampl
msedge.exe          pid=6856   started=13:48:27 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=6024   started=13:48:27 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=2584   started=13:48:27 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=4584   started=13:48:27 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=5544   started=13:48:27 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=3500   started=13:48:28 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 03 ftp URL + CRLF (28 bytes, first bytes:  f t p : / / f t p . e x a m p l  e . c o m / p u b / \r \n )
   qrexec-client-vm exit code: 0 after 207 ms
msedge.exe          pid=8408   started=13:48:34 title='New tab - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument ftp://ftp.example
msedge.exe          pid=5860   started=13:48:34 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=7484   started=13:48:34 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=780    started=13:48:34 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=608    started=13:48:34 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=5528   started=13:48:34 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
msedge.exe          pid=8212   started=13:48:35 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 04 uppercase scheme + LF (31 bytes, first bytes:  H T T P S : / / W W W . Q U B E  S - O S . O R G / N E W S / \n )
   qrexec-client-vm exit code: 0 after 205 ms
msedge.exe          pid=2832   started=13:48:41 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=2224   started=13:48:41 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=2528   started=13:48:41 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=4720   started=13:48:41 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=7048   started=13:48:41 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=8708   started=13:48:41 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=5896   started=13:48:41 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 05 two lines, the second a local path (61 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / i n t r o / \n )
   qrexec-client-vm exit code: 0 after 216 ms
msedge.exe          pid=8844   started=13:48:48 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=8960   started=13:48:48 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=4436   started=13:48:48 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=6240   started=13:48:48 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=5564   started=13:48:48 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=5944   started=13:48:48 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=3868   started=13:48:49 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 06 4096-byte https URL + LF (4097 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / a a a a a a a )
   qrexec-client-vm exit code: 0 after 219 ms
msedge.exe          pid=3556   started=13:48:55 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=8324   started=13:48:55 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=2176   started=13:48:55 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=2772   started=13:48:55 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=5724   started=13:48:55 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=8516   started=13:48:55 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=1548   started=13:48:56 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 07 4096-byte https URL + CRLF (4098 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / a a a a a a a )
   qrexec-client-vm exit code: 0 after 211 ms
msedge.exe          pid=784    started=13:49:02 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=8684   started=13:49:02 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=5100   started=13:49:02 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=4536   started=13:49:02 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=3260   started=13:49:02 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=4864   started=13:49:02 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=1580   started=13:49:03 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 08 empty request (0 bytes, first bytes: )
[20261215.134909.545-8576-E] wWinMain: empty or oversized URL request
   qrexec-client-vm exit code: 87 after 64 ms
killed test processes and removed markers
-- 09 LF only (1 bytes, first bytes:  \n )
[20261215.134916.285-3412-E] wWinMain: empty or oversized URL request
   qrexec-client-vm exit code: 87 after 57 ms
killed test processes and removed markers
-- 10 4097-byte https URL + LF (4098 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / a a a a a a a )
[20261215.134923.056-632-E] wWinMain: empty or oversized URL request
   qrexec-client-vm exit code: 87 after 58 ms
killed test processes and removed markers
-- 11 4096-byte https URL + bare CR at EOF (4097 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / a a a a a a a )
[20261215.134929.856-1500-E] wWinMain: empty or oversized URL request
   qrexec-client-vm exit code: 87 after 65 ms
killed test processes and removed markers
-- 12 https URL + bare CR at EOF (27 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / a \r )
[20261215.134936.621-6940-E] wWinMain: refusing to open: not an http(s) or ftp URL
   qrexec-client-vm exit code: 87 after 58 ms
killed test processes and removed markers
-- 13 https URL, NUL, local path (54 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / \0 C : \ W i n )
[20261215.134943.527-4964-E] wWinMain: refusing to open: not an http(s) or ftp URL
   qrexec-client-vm exit code: 87 after 58 ms
killed test processes and removed markers
-- 14 https URL with a bare CR (29 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / a \r b \n )
[20261215.134950.373-8892-E] wWinMain: refusing to open: not an http(s) or ftp URL
   qrexec-client-vm exit code: 87 after 74 ms
killed test processes and removed markers
-- 15 https URL + quote + extra argument + NUL (40 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / " - - n e w )
[20261215.134957.131-1308-E] wWinMain: refusing to open: not an http(s) or ftp URL
   qrexec-client-vm exit code: 87 after 57 ms
killed test processes and removed markers
-- 16 https URL with a space (29 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / a b \n )
[20261215.135003.976-1348-E] wWinMain: refusing to open: not an http(s) or ftp URL
   qrexec-client-vm exit code: 87 after 157 ms
killed test processes and removed markers
-- 17 https URL with a backslash (29 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / a \ b \n )
[20261215.135010.736-6828-E] wWinMain: refusing to open: not an http(s) or ftp URL
   qrexec-client-vm exit code: 87 after 59 ms
killed test processes and removed markers
-- 18 https URL with non-ASCII bytes (28 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / 303 251 \n )
[20261215.135017.492-7472-E] wWinMain: refusing to open: not an http(s) or ftp URL
   qrexec-client-vm exit code: 87 after 67 ms
killed test processes and removed markers
-- 19 file:// URL of calc.exe (36 bytes, first bytes:  f i l e : / / / C : / W i n d o  w s / S y s t e m 3 2 / c a l c )
[20261215.135024.267-1676-E] wWinMain: refusing to open: not an http(s) or ftp URL
   qrexec-client-vm exit code: 87 after 56 ms
killed test processes and removed markers
-- 20 file:// URL of calc.exe + NUL (37 bytes, first bytes:  f i l e : / / / C : / W i n d o  w s / S y s t e m 3 2 / c a l c )
[20261215.135031.027-224-E] wWinMain: refusing to open: not an http(s) or ftp URL
   qrexec-client-vm exit code: 87 after 58 ms
killed test processes and removed markers
-- 21 local path of calc.exe + NUL (29 bytes, first bytes:  C : \ W i n d o w s \ S y s t e  m 3 2 \ c a l c . e x e \0 )
[20261215.135037.837-6736-E] wWinMain: refusing to open: not an http(s) or ftp URL
   qrexec-client-vm exit code: 87 after 69 ms
killed test processes and removed markers
-- 22 local path of cmd.exe + NUL (28 bytes, first bytes:  C : \ W i n d o w s \ S y s t e  m 3 2 \ c m d . e x e \0 )
[20261215.135044.814-8580-E] wWinMain: refusing to open: not an http(s) or ftp URL
   qrexec-client-vm exit code: 87 after 67 ms
killed test processes and removed markers
--- the qube still answers: 2
/root/e2e/RESUBMIT-CODE-core-agent-windows/runs/pr20-patched3/screen.png (1024, 768) colours(64x48): 206
=== done 2026-12-15T13:53:17Z
```

</details>

<details><summary>Stock again</summary>

```
$ bash run-pr20.sh stock3-again
=== pr20 stock3-again 2026-12-15T13:53:20Z dom0 boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd
killed test processes and removed markers
open-url.exe sha256: d7932fa1e25a7541a1ec841e10b2bd3835becc37c4e66ca18c83adb37f3cfd42 ver=<public-ip>
vm-file-editor.exe sha256: b697880d6a25251223b3c21157140e17d46c33d9af97437184f24a3bec2759ca ver=<public-ip>
--- e2e-rcaw-mgmt: qvm-open-in-vm e2e-rcaw-win https://www.qubes-os.org/ (normal use)
   qvm-open-in-vm exit code: 0 after 289 ms
msedge.exe          pid=7800   started=13:53:30 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=5936   started=13:53:30 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=3876   started=13:53:30 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=7824   started=13:53:30 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=3816   started=13:53:30 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=7012   started=13:53:30 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=7232   started=13:53:30 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 01 https URL + LF (30 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / d o c / \n )
   qrexec-client-vm exit code: 0 after 216 ms
msedge.exe          pid=5224   started=13:53:37 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=7344   started=13:53:37 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=9144   started=13:53:37 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=1288   started=13:53:37 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=3712   started=13:53:37 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=2504   started=13:53:37 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=792    started=13:53:37 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 02 http URL, no line end (19 bytes, first bytes:  h t t p : / / e x a m p l e . c  o m / )
   qrexec-client-vm exit code: 0 after 208 ms
msedge.exe          pid=252    started=13:53:44 title='example.com - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument http://exampl
msedge.exe          pid=8808   started=13:53:44 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=6512   started=13:53:44 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=7340   started=13:53:44 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=2308   started=13:53:44 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=8524   started=13:53:44 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=6284   started=13:53:44 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 03 ftp URL + CRLF (28 bytes, first bytes:  f t p : / / f t p . e x a m p l  e . c o m / p u b / \r \n )
   qrexec-client-vm exit code: 0 after 210 ms
msedge.exe          pid=9084   started=13:53:51 title='New tab - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument ftp://ftp.example
msedge.exe          pid=4496   started=13:53:51 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=4144   started=13:53:51 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=7252   started=13:53:51 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=1720   started=13:53:51 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=8820   started=13:53:51 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
msedge.exe          pid=7144   started=13:53:51 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 04 uppercase scheme + LF (31 bytes, first bytes:  H T T P S : / / W W W . Q U B E  S - O S . O R G / N E W S / \n )
   qrexec-client-vm exit code: 0 after 214 ms
msedge.exe          pid=1248   started=13:53:58 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=4940   started=13:53:58 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=8224   started=13:53:58 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=1020   started=13:53:58 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=988    started=13:53:58 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=5416   started=13:53:58 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=8608   started=13:53:58 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 05 two lines, the second a local path (61 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / i n t r o / \n )
   qrexec-client-vm exit code: 0 after 250 ms
msedge.exe          pid=6164   started=13:54:05 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=4596   started=13:54:05 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=832    started=13:54:05 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=8868   started=13:54:05 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=6392   started=13:54:05 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=2984   started=13:54:05 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=2320   started=13:54:06 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 06 4096-byte https URL + LF (4097 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / a a a a a a a )
   qrexec-client-vm exit code: 0 after 210 ms
msedge.exe          pid=7996   started=13:54:12 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=7784   started=13:54:12 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=8968   started=13:54:12 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=5868   started=13:54:12 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=8208   started=13:54:12 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=9140   started=13:54:12 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=1804   started=13:54:13 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 07 4096-byte https URL + CRLF (4098 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / a a a a a a a )
   qrexec-client-vm exit code: 0 after 231 ms
msedge.exe          pid=7204   started=13:54:19 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=8944   started=13:54:19 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=5480   started=13:54:19 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=7224   started=13:54:20 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=1876   started=13:54:20 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=5932   started=13:54:20 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=3776   started=13:54:20 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 08 empty request (0 bytes, first bytes: )
[20261215.135426.842-2860-E] wWinMain: empty request
   qrexec-client-vm exit code: 87 after 62 ms
killed test processes and removed markers
-- 09 LF only (1 bytes, first bytes:  \n )
[20261215.135433.655-1852-E] wWinMain: ShellExecute failed failed with error 0x2: The system cannot find the file specified.

   qrexec-client-vm exit code: 2 after 69 ms
killed test processes and removed markers
-- 10 4097-byte https URL + LF (4098 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / a a a a a a a )
   qrexec-client-vm exit code: 0 after 217 ms
msedge.exe          pid=1828   started=13:54:40 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=1288   started=13:54:40 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=7688   started=13:54:40 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=7372   started=13:54:40 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=2696   started=13:54:40 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=6748   started=13:54:40 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=784    started=13:54:41 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 11 4096-byte https URL + bare CR at EOF (4097 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / a a a a a a a )
   qrexec-client-vm exit code: 0 after 203 ms
msedge.exe          pid=2892   started=13:54:47 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=9096   started=13:54:47 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=1992   started=13:54:47 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=4532   started=13:54:47 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=5084   started=13:54:47 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=5236   started=13:54:47 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=3808   started=13:54:48 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 12 https URL + bare CR at EOF (27 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / a \r )
   qrexec-client-vm exit code: 0 after 233 ms
msedge.exe          pid=272    started=13:54:54 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=6104   started=13:54:55 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=8224   started=13:54:55 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=3364   started=13:54:55 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=6192   started=13:54:55 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=7996   started=13:54:55 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=1280   started=13:54:55 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 13 https URL, NUL, local path (54 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / \0 C : \ W i n )
   qrexec-client-vm exit code: 0 after 231 ms
msedge.exe          pid=9072   started=13:55:02 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=8360   started=13:55:02 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=2224   started=13:55:02 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=5896   started=13:55:02 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=6564   started=13:55:02 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=4648   started=13:55:02 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=8764   started=13:55:02 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 14 https URL with a bare CR (29 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / a \r b \n )
   qrexec-client-vm exit code: 0 after 208 ms
msedge.exe          pid=6028   started=13:55:09 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=7556   started=13:55:09 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=3388   started=13:55:09 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=7836   started=13:55:09 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=6012   started=13:55:09 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=9160   started=13:55:09 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=5268   started=13:55:09 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 15 https URL + quote + extra argument + NUL (40 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / " - - n e w )
   qrexec-client-vm exit code: 0 after 203 ms
msedge.exe          pid=3960   started=13:55:16 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=2776   started=13:55:16 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=4492   started=13:55:16 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=1440   started=13:55:16 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=4504   started=13:55:16 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=7500   started=13:55:16 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=5312   started=13:55:16 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 16 https URL with a space (29 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / a b \n )
   qrexec-client-vm exit code: 0 after 203 ms
msedge.exe          pid=8148   started=13:55:23 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=3936   started=13:55:23 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=6444   started=13:55:23 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --subproc-heap-profiling --gpu-preferences=WAAAAAAAAA
msedge.exe          pid=7828   started=13:55:23 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=6744   started=13:55:23 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=8852   started=13:55:23 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --subproc-heap-profiling --video-ca
msedge.exe          pid=9060   started=13:55:23 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --subproc-heap-profiling --disable-
killed test processes and removed markers
-- 17 https URL with a backslash (29 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / a \ b \n )
   qrexec-client-vm exit code: 0 after 202 ms
msedge.exe          pid=9204   started=13:55:30 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=6516   started=13:55:30 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=8708   started=13:55:30 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=9064   started=13:55:30 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=2776   started=13:55:30 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=8760   started=13:55:30 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=1328   started=13:55:30 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 18 https URL with non-ASCII bytes (28 bytes, first bytes:  h t t p s : / / w w w . q u b e  s - o s . o r g / 303 251 \n )
   qrexec-client-vm exit code: 0 after 346 ms
msedge.exe          pid=5412   started=13:55:37 title='www.qubes-os.org - Profile 1 - Microsoft? Edge' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --single-argument https://
msedge.exe          pid=1152   started=13:55:37 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=crashpad-handler "--user-data-dir=C:\Users\user\AppData\Local\Mic
msedge.exe          pid=8312   started=13:55:37 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=network.mojom.NetworkService --lang=en
msedge.exe          pid=5932   started=13:55:37 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=gpu-process --gpu-preferences=WAAAAAAAAADgAAAEAAAAAAAAAAAAAGAAQAA
msedge.exe          pid=924    started=13:55:37 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=utility --utility-sub-type=storage.mojom.StorageService --lang=en
msedge.exe          pid=6620   started=13:55:37 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --video-capture-use-gpu-memory-buff
msedge.exe          pid=832    started=13:55:37 title='' cmdline="C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --type=renderer --pdf-upsell-enabled --disable-gpu-compositing --video-c
killed test processes and removed markers
-- 19 file:// URL of calc.exe (36 bytes, first bytes:  f i l e : / / / C : / W i n d o  w s / S y s t e m 3 2 / c a l c )
   qrexec-client-vm exit code: 0 after 395 ms
CalculatorApp.exe   pid=4804   started=13:55:44 title='Calculator' cmdline="C:\Program Files\WindowsApps\Microsoft.WindowsCalculator_11.2311.0.0_x64__8wekyb3d8bbwe\CalculatorApp.exe" -ServerName:App.A
killed test processes and removed markers
-- 20 file:// URL of calc.exe + NUL (37 bytes, first bytes:  f i l e : / / / C : / W i n d o  w s / S y s t e m 3 2 / c a l c )
   qrexec-client-vm exit code: 0 after 299 ms
CalculatorApp.exe   pid=7636   started=13:55:51 title='Calculator' cmdline="C:\Program Files\WindowsApps\Microsoft.WindowsCalculator_11.2311.0.0_x64__8wekyb3d8bbwe\CalculatorApp.exe" -ServerName:App.A
killed test processes and removed markers
-- 21 local path of calc.exe + NUL (29 bytes, first bytes:  C : \ W i n d o w s \ S y s t e  m 3 2 \ c a l c . e x e \0 )
   qrexec-client-vm exit code: 0 after 96 ms
CalculatorApp.exe   pid=8464   started=13:55:58 title='Calculator' cmdline="C:\Program Files\WindowsApps\Microsoft.WindowsCalculator_11.2311.0.0_x64__8wekyb3d8bbwe\CalculatorApp.exe" -ServerName:App.A
killed test processes and removed markers
-- 22 local path of cmd.exe + NUL (28 bytes, first bytes:  C : \ W i n d o w s \ S y s t e  m 3 2 \ c m d . e x e \0 )
   qrexec-client-vm exit code: 0 after 97 ms
cmd.exe             pid=8304   started=13:56:05 title='' cmdline="C:\Windows\System32\cmd.exe" 
WindowsTerminal.exe pid=6232   started=13:56:05 title='Administrator: C:\Windows\System32\cmd.exe' cmdline="C:\Program Files\WindowsApps\Microsoft.WindowsTerminal_1.18.10301.0_x64__8wekyb3d8bbwe\Windo
killed test processes and removed markers
--- the qube still answers: 2
/root/e2e/RESUBMIT-CODE-core-agent-windows/runs/pr20-stock3-again/screen.png (1024, 768) colours(64x48): 206
=== done 2026-12-15T13:56:13Z
```

</details>

<details><summary>EWDK build of this commit</summary>

```
WORKING: RESUBMIT-CODE-core-agent-windows - EWDK builds round 3 2026-12-15T13:29:47Z host=<lab-host> boot_id=4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725
pr20r3
=== 2026-12-15T13:29:56Z variant pr20r3 Release
BUILD agent-pr20r3-Release cfg=Release rc=0 warnings=0 errors=0 seconds=117
SHA256 pr20r3-Release open-url.exe 0565403a57af033b8a05dd901f37a3d894aeb94c2d6ecc7d947e34d46d9a3bcb ver=<public-ip>
SHA256 pr20r3-Release vm-file-editor.exe e4fa415599118988e858364a8f61888fd2dcbecc7511e268fbe49c71e3b620f9 ver=<public-ip>
RC_BUILD_STEP_DONE variant pr20r3 Release
=== 2026-12-15T13:31:56Z variant pr20r3 Debug
BUILD agent-pr20r3-Debug cfg=Debug rc=0 warnings=0 errors=0 seconds=117
SHA256 pr20r3-Debug open-url.exe be2fc3cf187f106c18a6d198038f74db158a07726ed39a13c2d835f4ebb418cc ver=<public-ip>
SHA256 pr20r3-Debug vm-file-editor.exe 5a8a07e5e1c24c4ab32c3d9c58852b9dc9506f7d8f609c50d93f989a07aafe11 ver=<public-ip>
RC_BUILD_STEP_DONE variant pr20r3 Debug
```

</details>
