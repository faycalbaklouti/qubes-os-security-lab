/* gui-fuzz: extra renames for the gui-agent build (see u22_redirect.h).  read/write/accept
 * are renamed so the Xorg-driver end of /var/run/xf86-qubes-socket can be answered
 * in-process; every other file descriptor is passed through to the real call. */
#ifndef U22_REDIRECT_AGENT_H
#define U22_REDIRECT_AGENT_H
#include "u22_redirect.h"
#define read u22_read
#define write u22_write
#define accept u22_accept
#endif
