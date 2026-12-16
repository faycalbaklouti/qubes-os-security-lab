/* gui-fuzz fuzz harness: force-included (-include) in front of every source file of the
 * code under test (xside.c, trayicon.c, png.c, txrx-vchan.c, double-buffer.c, error.c,
 * list.c; vmside.c and friends for the agent).  It only renames calls that end or leave the
 * process, talk to other processes, or allocate memory, so the harness can model them:
 *   - exit, _exit, abort, assert, err, errx -> end of the current fuzz input (or a real abort)
 *   - fork, waitpid, exec family, system    -> no child process is ever started
 *   - connect                           -> the qrexec policy socket is answered in-process
 *   - ioctl                             -> IOCTL_GNTDEV_MAP_GRANT_REF succeeds (no Xen here)
 *   - malloc, calloc, realloc, free, strdup -> tracked, so memory held when an input ends early
 *                                          can be released (in the real daemon the process dies)
 *   - XCreatePixmap, XFreePixmap, XCreateBitmapFromData -> same, for server-side pixmaps
 *   - libnotify calls                   -> no D-Bus traffic
 *   - getrandom, clock_gettime          -> deterministic
 * No statement of the code under test is changed. */
#ifndef U22_REDIRECT_H
#define U22_REDIRECT_H

#define exit u22_exit
#define _exit u22__exit
#define abort u22_abort
#define __assert_fail u22_assert_fail
#define err u22_err
#define errx u22_errx
#define fork u22_fork
#define waitpid u22_waitpid
#define execl u22_execl
#define execlp u22_execlp
#define execv u22_execv
#define execve u22_execve
#define system u22_system
#define connect u22_connect
#define ioctl u22_ioctl
/* double-buffer.c keeps one static buffer for the whole process lifetime; it is built with
 * -DU22_NO_ALLOC_TRACK so that buffer is not released between inputs */
#ifndef U22_NO_ALLOC_TRACK
#define malloc u22_malloc
#define calloc u22_calloc
#define realloc u22_realloc
#define free u22_free
#define strdup u22_strdup
#endif
#define getrandom u22_getrandom
#define clock_gettime u22_clock_gettime
#define XCreatePixmap u22_XCreatePixmap
#define XFreePixmap u22_XFreePixmap
#define XCreateBitmapFromData u22_XCreateBitmapFromData
#define notify_init u22_notify_init
#define notify_uninit u22_notify_uninit
#define notify_notification_new u22_notify_notification_new
#define notify_notification_set_timeout u22_notify_notification_set_timeout
#define notify_notification_show u22_notify_notification_show

#endif
