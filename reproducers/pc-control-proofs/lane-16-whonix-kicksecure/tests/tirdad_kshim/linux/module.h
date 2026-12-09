#ifndef _KSHIM_LINUX_MODULE_H
#define _KSHIM_LINUX_MODULE_H
struct module { const char *name; };
#define THIS_MODULE ((struct module *)0)
#define module_init(fn)
#define module_exit(fn)
#define MODULE_LICENSE(s)
#define MODULE_AUTHOR(s)
#define MODULE_DESCRIPTION(s)
#define MODULE_INFO(tag, info)
#endif
