/*
 * Runs v4l2loopback_control_ioctl() from v4l2loopback.c in user space. The
 * function is cut out of the source (extract-function.sh) and the kernel
 * and V4L2 calls it makes are stand-ins. One test per process.
 * Usage: v4l2loopback_harness NAME
 */
#include <errno.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>

typedef uint32_t __u32;
typedef int32_t __s32;
#define __user
#include "v4l2loopback.h"

#define V4L2LOOPBACK_VERSION_CODE 0x000f04
#define MARK() do { } while (0)
/* the numbers of the legacy ioctls only have to differ */
#define V4L2LOOPBACK_CTL_ADD_legacy 0x4C80
#define V4L2LOOPBACK_CTL_REMOVE_legacy 0x4C81
#define V4L2LOOPBACK_CTL_QUERY_legacy 0x4C82

struct file;
struct mutex { int locked; };
struct video_device { int num; };
struct v4l2_loopback_device {
	struct { int counter; } open_count;
	struct video_device *vdev;
	char card_label[32];
	__u32 min_width, min_height, max_width, max_height;
	int announce_all_caps, buffer_count, max_openers;
};

static struct mutex v4l2loopback_ctl_mutex;
static int debug;
static int created, looked_up;
static struct v4l2_loopback_config created_with;
static struct video_device vdev7 = { 7 };
static struct v4l2_loopback_device dev7 = {
	.vdev = &vdev7, .card_label = "loopback", .max_width = 640, .max_height = 480,
};

static int mutex_lock_killable(struct mutex *m) { m->locked = 1; return 0; }
static void mutex_unlock(struct mutex *m) { m->locked = 0; }

/* The address 1 is a pointer that user space cannot read. */
static unsigned long copy_from_user(void *to, const void *from, unsigned long n)
{
	if (from == (void *)1)
		return n;
	memcpy(to, from, n);
	return 0;
}
static unsigned long copy_to_user(void *to, const void *from, unsigned long n)
{
	if (to == (void *)1)
		return n;
	memcpy(to, from, n);
	return 0;
}

static int v4l2_loopback_add(struct v4l2_loopback_config *conf, int *ret_nr)
{
	created++;
	if (conf)
		created_with = *conf;
	*ret_nr = 7;
	return 0;
}
static int v4l2loopback_lookup(__u32 device_nr, struct v4l2_loopback_device **dev)
{
	looked_up++;
	if (device_nr != 7)
		return -ENODEV;
	if (dev)
		*dev = &dev7;
	return 0;
}
static void v4l2_loopback_remove(struct v4l2_loopback_device *dev) { (void)dev; }

#include "control_ioctl.c"

static void fail(const char *what)
{
	fprintf(stderr, "FAIL: %s\n", what);
	exit(1);
}
#define CHECK(cond) do { if (!(cond)) fail(#cond); } while (0)

static void t_add_unreadable_argument(void)
{
	CHECK(v4l2loopback_control_ioctl(NULL, V4L2LOOPBACK_CTL_ADD, 1) == -EFAULT);
	CHECK(created == 0);
}

static void t_query_unreadable_argument(void)
{
	CHECK(v4l2loopback_control_ioctl(NULL, V4L2LOOPBACK_CTL_QUERY, 1) == -EFAULT);
	CHECK(looked_up == 0);
}

static void t_add_with_configuration(void)
{
	struct v4l2_loopback_config conf;

	memset(&conf, 0, sizeof(conf));
	conf.output_nr = 7;
	conf.max_width = 1920;
	snprintf(conf.card_label, sizeof(conf.card_label), "%s", "camera");
	CHECK(v4l2loopback_control_ioctl(NULL, V4L2LOOPBACK_CTL_ADD, (unsigned long)&conf) == 7);
	CHECK(created == 1);
	CHECK(created_with.max_width == 1920);
	CHECK(strcmp(created_with.card_label, "camera") == 0);
}

static void t_add_without_configuration(void)
{
	CHECK(v4l2loopback_control_ioctl(NULL, V4L2LOOPBACK_CTL_ADD, 0) == 7);
	CHECK(created == 1);
}

static void t_query_device(void)
{
	struct v4l2_loopback_config conf;

	memset(&conf, 0, sizeof(conf));
	conf.output_nr = 7;
	CHECK(v4l2loopback_control_ioctl(NULL, V4L2LOOPBACK_CTL_QUERY, (unsigned long)&conf) == 0);
	CHECK(conf.max_width == 640 && conf.max_height == 480);
	CHECK(strcmp(conf.card_label, "loopback") == 0);
	conf.output_nr = 9;
	CHECK(v4l2loopback_control_ioctl(NULL, V4L2LOOPBACK_CTL_QUERY, (unsigned long)&conf) == -ENODEV);
}

static const struct {
	const char *name;
	void (*fn)(void);
} tests[] = {
	{ "add_unreadable_argument", t_add_unreadable_argument },
	{ "query_unreadable_argument", t_query_unreadable_argument },
	{ "add_with_configuration", t_add_with_configuration },
	{ "add_without_configuration", t_add_without_configuration },
	{ "query_device", t_query_device },
};

int main(int argc, char **argv)
{
	size_t i;

	if (argc != 2)
		return 2;
	if (!strcmp(argv[1], "--list")) {
		for (i = 0; i < sizeof(tests) / sizeof(tests[0]); i++)
			puts(tests[i].name);
		return 0;
	}
	for (i = 0; i < sizeof(tests) / sizeof(tests[0]); i++) {
		if (!strcmp(argv[1], tests[i].name)) {
			tests[i].fn();
			puts("ok");
			return 0;
		}
	}
	return 2;
}
