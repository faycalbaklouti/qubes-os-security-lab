Full traces of the live run (bare-metal Qubes OS 4.3.2; verbatim output of `t48.sh` and `t48r.sh`):

<details><summary>Before and after: qvc.Webcam+dev-video1 with the release4.3 sender, then with this commit</summary>

```
# in e2e-l2-camrx:
timeout 10 qrexec-client-vm e2e-l2-cam2 qvc.Webcam+dev-video1 > /tmp/q.bin; echo $?; wc -c < /tmp/q.bin

== 2026-12-12T14:41:13Z qubes-video-companion#48 head 63d4b5b8c828 (cherry-picked onto release4.3 as 76269512)
host: dom0 Qubes release 4.3.2 (R4.3) kernel 6.18.64-1.qubes.fc41.x86_64 xen 4.19.6
-- temporary policy /etc/qubes/policy.d/29-e2e-l2.policy:
   qvc.Webcam * e2e-l2-camrx e2e-l2-cam2 allow
   qvc.WebcamDetach * e2e-l2-cam2 e2e-l2-camrx allow
   qvc.WebcamAttach * e2e-l2-cam2 e2e-l2-camrx allow
vivid (platform:vivid-000):
	/dev/video0
	/dev/media0
qubes-video-companion-sender-4.3.2-1.vcvm43.fc44.noarch
6.18.64-1.qubes.fc41.x86_64

######## stock sender (release4.3 build)
   [stock-video1] in e2e-l2-cam2 while the call runs: sender processes: 1; QubesDB: dev-video0/connected-to =  dev-video0/formats/00 = 320x180x1 dev-video0/formats/01 = 320x180x2 dev-video0/formats/02 = 320x180x4 dev-video0/formats/03 = 320x180x5 dev-video0/formats/04 = 320x180x10 dev-video0/formats/05 = 320x180x12 dev-video0/formats/06 = 320x180x15 dev-video0/formats/07 = 320x180x25 dev-video0/formats/08 = 320x180x30 dev-video0/formats/09 = 320x180x40 dev-video0/formats/10 = 320x180x50 dev-video0/formats/100 = 3840x2160x15 dev-video0/formats/11 = 320x180x60 dev-video0/formats/12 = 320x180x120 dev-video0/formats/13 = 320x240x1 dev-video0/formats/14 = 320x240x2 dev-video0/formats/15 = 320x240x4 dev-video0/formats/16 = 320x240x5 dev-video0/formats/17 = 320x240x10 dev-video0/formats/18 = 320x240x12 dev-video0/formats/19 = 320x240x15 dev-video0/formats/20 = 320x240x25 dev-video0/formats/21 = 320x240x30 dev-video0/formats/22 = 320x240x40 dev-video0/formats/23 = 320x240x50 dev-video0/formats/24 = 320x240x60 dev-video0/formats/25 = 320x240x120 dev-video0/formats/26 = 640x360x1 dev-video0/formats/27 = 640x360x2 dev-video0/formats/28 = 640x360x4 dev-video0/formats/29 = 640x360x5 dev-video0/formats/30 = 640x360x10 dev-video0/formats/31 = 640x360x12 dev-video0/formats/32 = 640x360x15 dev-video0/formats/33 = 640x360x25 dev-video0/formats/34 = 640x360x30 dev-video0/formats/35 = 640x360x40 dev-video0/formats/36 = 640x360x50 dev-video0/formats/37 = 640x360x60 dev-video0/formats/38 = 640x360x120 dev-video0/formats/39 = 640x480x1 dev-video0/formats/40 = 640x480x2 dev-video0/formats/41 = 640x480x4 dev-video0/formats/42 = 640x480x5 dev-video0/formats/43 = 640x480x10 dev-video0/formats/44 = 640x480x12 dev-video0/formats/45 = 640x480x15 dev-video0/formats/46 = 640x480x25 dev-video0/formats/47 = 640x480x30 dev-video0/formats/48 = 640x480x40 dev-video0/formats/49 = 640x480x50 dev-video0/formats/50 = 640x480x60 dev-video0/formats/51 = 640x480x120 dev-video0/formats/52 = 1280x720x1 dev-video0/formats/53 = 1280x720x2 dev-video0/formats/54 = 1280x720x4 dev-video0/formats/55 = 1280x720x5 dev-video0/formats/56 = 1280x720x10 dev-video0/formats/57 = 1280x720x12 dev-video0/formats/58 = 1280x720x15 dev-video0/formats/59 = 1280x720x25 dev-video0/formats/60 = 1280x720x30 dev-video0/formats/61 = 1280x720x40 dev-video0/formats/62 = 1280x720x50 dev-video0/formats/63 = 1280x720x60 dev-video0/formats/64 = 1280x960x1 dev-video0/formats/65 = 1280x960x2 dev-video0/formats/66 = 1280x960x4 dev-video0/formats/67 = 1280x960x5 dev-video0/formats/68 = 1280x960x10 dev-video0/formats/69 = 1280x960x12 dev-video0/formats/70 = 1280x960x15 dev-video0/formats/71 = 1280x960x25 dev-video0/formats/72 = 1280x960x30 dev-video0/formats/73 = 1280x960x40 dev-video0/formats/74 = 1280x960x50 dev-video0/formats/75 = 1280x960x60 dev-video0/formats/76 = 1600x1200x1 dev-video0/formats/77 = 1600x1200x2 dev-video0/formats/78 = 1600x1200x4 dev-video0/formats/79 = 1600x1200x5 dev-video0/formats/80 = 1600x1200x10 dev-video0/formats/81 = 1600x1200x12 dev-video0/formats/82 = 1600x1200x15 dev-video0/formats/83 = 1600x1200x25 dev-video0/formats/84 = 1600x1200x30 dev-video0/formats/85 = 1920x1080x1 dev-video0/formats/86 = 1920x1080x2 dev-video0/formats/87 = 1920x1080x4 dev-video0/formats/88 = 1920x1080x5 dev-video0/formats/89 = 1920x1080x10 dev-video0/formats/90 = 1920x1080x12 dev-video0/formats/91 = 1920x1080x15 dev-video0/formats/92 = 1920x1080x25 dev-video0/formats/93 = 1920x1080x30 dev-video0/formats/94 = 3840x2160x1 dev-video0/formats/95 = 3840x2160x2 dev-video0/formats/96 = 3840x2160x4 dev-video0/formats/97 = 3840x2160x5 dev-video0/formats/98 = 3840x2160x10 dev-video0/formats/99 = 3840x2160x12 dev-video1/connected-to = e2e-l2-camrx 
   [stock-video1] qvc.Webcam+dev-video1: exit code 124, 1073733632 bytes of video received in 10 s
   [stock-video1] sender messages: Dec 12 14:41:32 e2e-l2-cam2 qvc.Webcam+dev-video1-e2e-l2-camrx[1006]: (webcam.py:1005): Gdk-CRITICAL **: 14:41:32.324: gdk_window_thaw_toplevel_updates: assertion 'window->update_and_descendants_freez
Dec 12 14:41:41 e2e-l2-cam2 python3[1005]: detected unhandled Python exception in '/usr/share/qubes-video-companion/sender/webcam.py'

######## PR sender installed in e2e-l2-cam2 (non-persistent AppVM root; e2e-l2-cam2 restarted first so no stock sender is left)
/dev/video0
qubes-video-companion-sender-4.3.2-1.v########################################
qubes-video-companion-sender-4.3.2-1.vcvm48.fc44.noarch
   [pr48-video1] qvc.Webcam+dev-video1: exit code 1, 0 bytes of video received in 10 s
   [pr48-video1] in e2e-l2-cam2 while the call runs: sender processes: 0; QubesDB: dev-video0/connected-to =  dev-video0/formats/00 = 320x180x1 dev-video0/formats/01 = 320x180x2 dev-video0/formats/02 = 320x180x4 dev-video0/formats/03 = 320x180x5 dev-video0/formats/04 = 320x180x10 dev-video0/formats/05 = 320x180x12 dev-video0/formats/06 = 320x180x15 dev-video0/formats/07 = 320x180x25 dev-video0/formats/08 = 320x180x30 dev-video0/formats/09 = 320x180x40 dev-video0/formats/10 = 320x180x50 dev-video0/formats/100 = 3840x2160x15 dev-video0/formats/11 = 320x180x60 dev-video0/formats/12 = 320x180x120 dev-video0/formats/13 = 320x240x1 dev-video0/formats/14 = 320x240x2 dev-video0/formats/15 = 320x240x4 dev-video0/formats/16 = 320x240x5 dev-video0/formats/17 = 320x240x10 dev-video0/formats/18 = 320x240x12 dev-video0/formats/19 = 320x240x15 dev-video0/formats/20 = 320x240x25 dev-video0/formats/21 = 320x240x30 dev-video0/formats/22 = 320x240x40 dev-video0/formats/23 = 320x240x50 dev-video0/formats/24 = 320x240x60 dev-video0/formats/25 = 320x240x120 dev-video0/formats/26 = 640x360x1 dev-video0/formats/27 = 640x360x2 dev-video0/formats/28 = 640x360x4 dev-video0/formats/29 = 640x360x5 dev-video0/formats/30 = 640x360x10 dev-video0/formats/31 = 640x360x12 dev-video0/formats/32 = 640x360x15 dev-video0/formats/33 = 640x360x25 dev-video0/formats/34 = 640x360x30 dev-video0/formats/35 = 640x360x40 dev-video0/formats/36 = 640x360x50 dev-video0/formats/37 = 640x360x60 dev-video0/formats/38 = 640x360x120 dev-video0/formats/39 = 640x480x1 dev-video0/formats/40 = 640x480x2 dev-video0/formats/41 = 640x480x4 dev-video0/formats/42 = 640x480x5 dev-video0/formats/43 = 640x480x10 dev-video0/formats/44 = 640x480x12 dev-video0/formats/45 = 640x480x15 dev-video0/formats/46 = 640x480x25 dev-video0/formats/47 = 640x480x30 dev-video0/formats/48 = 640x480x40 dev-video0/formats/49 = 640x480x50 dev-video0/formats/50 = 640x480x60 dev-video0/formats/51 = 640x480x120 dev-video0/formats/52 = 1280x720x1 dev-video0/formats/53 = 1280x720x2 dev-video0/formats/54 = 1280x720x4 dev-video0/formats/55 = 1280x720x5 dev-video0/formats/56 = 1280x720x10 dev-video0/formats/57 = 1280x720x12 dev-video0/formats/58 = 1280x720x15 dev-video0/formats/59 = 1280x720x25 dev-video0/formats/60 = 1280x720x30 dev-video0/formats/61 = 1280x720x40 dev-video0/formats/62 = 1280x720x50 dev-video0/formats/63 = 1280x720x60 dev-video0/formats/64 = 1280x960x1 dev-video0/formats/65 = 1280x960x2 dev-video0/formats/66 = 1280x960x4 dev-video0/formats/67 = 1280x960x5 dev-video0/formats/68 = 1280x960x10 dev-video0/formats/69 = 1280x960x12 dev-video0/formats/70 = 1280x960x15 dev-video0/formats/71 = 1280x960x25 dev-video0/formats/72 = 1280x960x30 dev-video0/formats/73 = 1280x960x40 dev-video0/formats/74 = 1280x960x50 dev-video0/formats/75 = 1280x960x60 dev-video0/formats/76 = 1600x1200x1 dev-video0/formats/77 = 1600x1200x2 dev-video0/formats/78 = 1600x1200x4 dev-video0/formats/79 = 1600x1200x5 dev-video0/formats/80 = 1600x1200x10 dev-video0/formats/81 = 1600x1200x12 dev-video0/formats/82 = 1600x1200x15 dev-video0/formats/83 = 1600x1200x25 dev-video0/formats/84 = 1600x1200x30 dev-video0/formats/85 = 1920x1080x1 dev-video0/formats/86 = 1920x1080x2 dev-video0/formats/87 = 1920x1080x4 dev-video0/formats/88 = 1920x1080x5 dev-video0/formats/89 = 1920x1080x10 dev-video0/formats/90 = 1920x1080x12 dev-video0/formats/91 = 1920x1080x15 dev-video0/formats/92 = 1920x1080x25 dev-video0/formats/93 = 1920x1080x30 dev-video0/formats/94 = 3840x2160x1 dev-video0/formats/95 = 3840x2160x2 dev-video0/formats/96 = 3840x2160x4 dev-video0/formats/97 = 3840x2160x5 dev-video0/formats/98 = 3840x2160x10 dev-video0/formats/99 = 3840x2160x12 
   [pr48-video1] sender messages: Dec 12 14:41:57 e2e-l2-cam2 qvc.Webcam+dev-video1-e2e-l2-camrx[1036]: Unsupported webcam port (dev-video1), only 'dev-video0' supported
```

</details>

<details><summary>Regression: normal webcam share with this commit</summary>

```
######## regression with the PR sender: 'qubes-video-companion webcam e2e-l2-cam2' in e2e-l2-camrx
   receiver: Receiving video stream at 3840x2160 15 FPS... 
   processes in e2e-l2-camrx: 931 timeout 150 qubes-video-companion webcam e2e-l2-cam2;932 /usr/bin/bash /usr/bin/qubes-video-companion webcam e2e-l2-cam2;943 qrexec-client-vm --filter-escape-chars-stderr -- e2e-l2-cam2 qvc.Webcam+ /usr/share/qubes-video-companion/receiver/r;
   processes in e2e-l2-cam2: 1012 /usr/bin/python3 -- /usr/share/qubes-video-companion/sender/webcam.py;
   loopback device in e2e-l2-camrx: /dev/video0
   frames from /dev/video0: gst exit 0
   viewer window on dom0: 81789329
/root/e2e/L2/shots/48/48-regress-webcam-stream.png (1024, 768) colours 3261 black% 3.8
policy file removed: ls: cannot access '/etc/qubes/policy.d/29-e2e-l2.policy': No such file or directory
e2e-l2-cam2 and e2e-l2-camrx shut down
```

</details>
