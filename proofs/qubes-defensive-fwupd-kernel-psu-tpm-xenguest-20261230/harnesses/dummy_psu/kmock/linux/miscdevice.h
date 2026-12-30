#ifndef KMOCK_MISCDEVICE_H
#define KMOCK_MISCDEVICE_H
#include <linux/fs.h>
#define MISC_DYNAMIC_MINOR 255
struct miscdevice {
	int minor;
	const char *name;
	const struct file_operations *fops;
	unsigned short mode;
};
static inline int misc_register(struct miscdevice *misc) { (void)misc; return 0; }
static inline void misc_deregister(struct miscdevice *misc) { (void)misc; }
#endif
