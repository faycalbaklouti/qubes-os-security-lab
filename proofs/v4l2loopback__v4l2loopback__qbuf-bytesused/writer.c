// writer.c - ordinary MMAP streaming writer for the v4l2loopback regression test (lane K1b).
// usage: writer /dev/videoN MJPG|YUYV frames.hdr|- seconds
// MJPG: plays the frames of a v4l2-ctl style .hdr file (BE 'Vhdr' id, BE length, data), bytesused = JPEG size.
// YUYV: generates 640x480 frames, bytesused = sizeimage.
#include <arpa/inet.h>
#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <sys/time.h>
#include <time.h>
#include <unistd.h>
#include <linux/videodev2.h>

#define NBUF 4
static int xioctl(int fd, unsigned long r, void *a)
{
	int e;
	do
		e = ioctl(fd, r, a);
	while (e < 0 && errno == EINTR);
	return e;
}
#define DIE(s) do { perror(s); exit(1); } while (0)

int main(int argc, char **argv)
{
	if (argc != 5)
		return fprintf(stderr, "usage: %s dev MJPG|YUYV hdr|- seconds\n", argv[0]), 2;
	int mjpg = !strcmp(argv[2], "MJPG");
	unsigned char *frames = NULL; size_t nfr = 0, fsz[256], foff[256];
	if (mjpg) {
		FILE *f = fopen(argv[3], "rb"); if (!f) DIE("hdr");
		static unsigned char all[64 << 20]; size_t n = fread(all, 1, sizeof(all), f), i = 0; fclose(f);
		while (i + 8 <= n && nfr < 256) {
			uint32_t len; memcpy(&len, all + i + 4, 4); len = ntohl(len);
			foff[nfr] = i + 8; fsz[nfr++] = len; i += 8 + len;
		}
		frames = all;
	}
	int fd = open(argv[1], O_RDWR); if (fd < 0) DIE("open");
	struct v4l2_format f; memset(&f, 0, sizeof(f));
	f.type = V4L2_BUF_TYPE_VIDEO_OUTPUT; f.fmt.pix.width = 640; f.fmt.pix.height = 480;
	f.fmt.pix.pixelformat = mjpg ? V4L2_PIX_FMT_MJPEG : V4L2_PIX_FMT_YUYV; f.fmt.pix.field = V4L2_FIELD_NONE;
	if (xioctl(fd, VIDIOC_S_FMT, &f)) DIE("S_FMT");
	struct v4l2_requestbuffers rb = { .count = NBUF, .type = V4L2_BUF_TYPE_VIDEO_OUTPUT, .memory = V4L2_MEMORY_MMAP };
	if (xioctl(fd, VIDIOC_REQBUFS, &rb)) DIE("REQBUFS");
	void *p[NBUF]; uint32_t blen = 0;
	for (unsigned i = 0; i < rb.count; i++) {
		struct v4l2_buffer b = { .index = i, .type = rb.type, .memory = V4L2_MEMORY_MMAP };
		if (xioctl(fd, VIDIOC_QUERYBUF, &b)) DIE("QUERYBUF");
		p[i] = mmap(NULL, b.length, PROT_READ | PROT_WRITE, MAP_SHARED, fd, b.m.offset);
		if (p[i] == MAP_FAILED)
			DIE("mmap");
		blen = b.length;
	}
	fprintf(stderr, "writer: %s, %u buffers of %u bytes, sizeimage %u, %zu source frames\n",
		argv[2], rb.count, blen, f.fmt.pix.sizeimage, nfr);
	int type = V4L2_BUF_TYPE_VIDEO_OUTPUT; unsigned long n = 0;
	time_t end = time(NULL) + atoi(argv[4]);
	if (xioctl(fd, VIDIOC_STREAMON, &type)) DIE("STREAMON");
	while (time(NULL) < end) {
		struct v4l2_buffer b = { .type = type, .memory = V4L2_MEMORY_MMAP };
		if (n < rb.count) b.index = n;
		else if (xioctl(fd, VIDIOC_DQBUF, &b)) DIE("DQBUF");
		if (mjpg) {
			size_t k = n % nfr; memcpy(p[b.index], frames + foff[k], fsz[k]); b.bytesused = fsz[k];
		} else {
			memset(p[b.index], (int)(n & 0xff), f.fmt.pix.sizeimage); b.bytesused = f.fmt.pix.sizeimage;
		}
		gettimeofday(&b.timestamp, NULL);
		if (xioctl(fd, VIDIOC_QBUF, &b)) DIE("QBUF");
		n++; usleep(33000);
	}
	xioctl(fd, VIDIOC_STREAMOFF, &type);
	fprintf(stderr, "writer: queued %lu frames\n", n);
	return 0;
}
