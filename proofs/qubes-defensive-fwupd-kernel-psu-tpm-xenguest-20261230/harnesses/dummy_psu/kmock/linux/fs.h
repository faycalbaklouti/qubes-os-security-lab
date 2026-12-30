#ifndef KMOCK_FS_H
#define KMOCK_FS_H
#include <linux/kernel.h>
struct inode { int unused; };
struct file { void *private_data; };
struct file_operations {
	ssize_t (*read)(struct file *, char __user *, size_t, loff_t *);
	ssize_t (*write)(struct file *, const char *, size_t, loff_t *);
	int (*open)(struct inode *, struct file *);
	int (*release)(struct inode *, struct file *);
	long (*unlocked_ioctl)(struct file *, unsigned int, unsigned long);
};
#endif
