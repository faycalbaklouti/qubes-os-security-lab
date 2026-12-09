#ifndef _KSHIM_NETNS_HASH_H
#define _KSHIM_NETNS_HASH_H
#include <net/net_namespace.h>
static inline u32 net_hash_mix(const struct net *net) {
    return net ? net->hash_mix : 0;
}
#endif
