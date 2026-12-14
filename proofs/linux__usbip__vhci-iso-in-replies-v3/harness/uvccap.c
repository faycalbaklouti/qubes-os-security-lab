// uvccap: stream from a UVC device and check each 32x16 YUYV frame against
// the fake server's pattern (byte i == byte 0 + i, mod 256).
#include <errno.h>
#include <fcntl.h>
#include <linux/videodev2.h>
#include <poll.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <time.h>
#include <unistd.h>

int main(int argc, char **argv)
{
	const char *dev = argc > 1 ? argv[1] : "/dev/video0";
	int want = argc > 2 ? atoi(argv[2]) : 20, tmo = argc > 3 ? atoi(argv[3]) : 10;
	int fd = open(dev, O_RDWR);
	if (fd < 0) { perror("UVCCAP open"); return 1; }
	struct v4l2_format fmt = { .type = V4L2_BUF_TYPE_VIDEO_CAPTURE };
	fmt.fmt.pix.width = 32;
	fmt.fmt.pix.height = 16;
	fmt.fmt.pix.pixelformat = V4L2_PIX_FMT_YUYV;
	fmt.fmt.pix.field = V4L2_FIELD_NONE;
	if (ioctl(fd, VIDIOC_S_FMT, &fmt) < 0) { perror("UVCCAP S_FMT"); return 1; }
	printf("UVCCAP fmt %ux%u sizeimage=%u\n", fmt.fmt.pix.width, fmt.fmt.pix.height, fmt.fmt.pix.sizeimage);
	struct v4l2_requestbuffers rb = { .count = 4, .type = V4L2_BUF_TYPE_VIDEO_CAPTURE, .memory = V4L2_MEMORY_MMAP };
	if (ioctl(fd, VIDIOC_REQBUFS, &rb) < 0) { perror("UVCCAP REQBUFS"); return 1; }
	unsigned char *mem[8];
	for (unsigned i = 0; i < rb.count && i < 8; i++) {
		struct v4l2_buffer b = { .type = rb.type, .memory = rb.memory, .index = i };
		if (ioctl(fd, VIDIOC_QUERYBUF, &b) < 0) { perror("UVCCAP QUERYBUF"); return 1; }
		mem[i] = mmap(NULL, b.length, PROT_READ | PROT_WRITE, MAP_SHARED, fd, b.m.offset);
		if (mem[i] == MAP_FAILED) { perror("UVCCAP mmap"); return 1; }
		if (ioctl(fd, VIDIOC_QBUF, &b) < 0) { perror("UVCCAP QBUF"); return 1; }
	}
	enum v4l2_buf_type t = V4L2_BUF_TYPE_VIDEO_CAPTURE;
	if (ioctl(fd, VIDIOC_STREAMON, &t) < 0) { perror("UVCCAP STREAMON"); return 1; }
	int got = 0, good = 0, bad = 0;
	time_t end = time(NULL) + tmo;
	while (got < want && time(NULL) < end) {
		struct pollfd p = { .fd = fd, .events = POLLIN };
		if (poll(&p, 1, 1000) <= 0)
			continue;
		if (p.revents & (POLLERR | POLLHUP)) { printf("UVCCAP poll error revents=0x%x\n", p.revents); break; }
		struct v4l2_buffer b = { .type = t, .memory = V4L2_MEMORY_MMAP };
		if (ioctl(fd, VIDIOC_DQBUF, &b) < 0) {
			if (errno == EAGAIN)
				continue;
			printf("UVCCAP DQBUF error %d\n", errno);
			break;
		}
		const unsigned char *d = mem[b.index];
		int ok = b.bytesused == fmt.fmt.pix.sizeimage && !(b.flags & V4L2_BUF_FLAG_ERROR);
		for (unsigned i = 1; ok && i < b.bytesused; i++)
			if (d[i] != (unsigned char)(d[0] + i))
				ok = 0;
		printf("UVCCAP frame seq=%u bytesused=%u flags=0x%x first=%02x pattern_ok=%d\n",
		       b.sequence, b.bytesused, b.flags, b.bytesused ? d[0] : 0, ok);
		got++;
		if (ok) good++; else bad++;
		ioctl(fd, VIDIOC_QBUF, &b);
	}
	ioctl(fd, VIDIOC_STREAMOFF, &t);
	printf("UVCCAP_DONE got=%d good=%d bad=%d\n", got, good, bad);
	return 0;
}
