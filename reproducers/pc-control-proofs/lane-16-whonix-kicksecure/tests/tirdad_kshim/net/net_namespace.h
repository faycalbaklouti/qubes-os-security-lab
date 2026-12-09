#ifndef _KSHIM_NET_NAMESPACE_H
#define _KSHIM_NET_NAMESPACE_H
#include <linux/types.h>
struct net {
    struct {
        int sysctl_tcp_timestamps;
    } ipv4;
    u32 hash_mix;
};
#endif
