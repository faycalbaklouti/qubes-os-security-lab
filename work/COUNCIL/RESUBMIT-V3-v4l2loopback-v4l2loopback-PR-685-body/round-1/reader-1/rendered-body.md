A v4l2loopback writer can queue a frame whose reported size far exceeds its buffer. The next reader hits a kernel BUG and is killed.

This affects variable-size formats such as MJPEG and the default format before the first S_FMT. Here `vidioc_qbuf()` stores `bytesused` unchanged. The other branch clamps it to `sizeimage`. `read()` then copies that many bytes out of the frame buffer. Clamp the stored `bytesused` to the buffer length, as `write()` does. QUERYBUF then reports the clamped size too.

[collapsed: Testing and verification]

[collapsed: Before (main): ./poc /dev/video0 bytes-mjpeg, then on a fresh boot ./poc /dev/video0 bytes-default]

[collapsed: After (this branch): ./poc /dev/video0 bytes-mjpeg]

[collapsed: Normal use (this branch): ffmpeg -re -f lavfi -i testsrc=size=640x480:rate=30 -c:v mjpeg -pix_fmt yuvj422p -q:v 3 -frames:v 240 -f v4l2 /dev/video0, read by v4l2-ctl -d /dev/video0 --stream-mmap --stream-count=45 --stream-to-hdr]

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the before and after tests in a throwaway Ubuntu VM, with no step checked by hand.
