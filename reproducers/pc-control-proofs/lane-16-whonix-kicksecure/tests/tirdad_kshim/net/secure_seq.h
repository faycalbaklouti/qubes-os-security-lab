#ifndef _KSHIM_NET_SECURE_SEQ_H
#define _KSHIM_NET_SECURE_SEQ_H
#include <linux/types.h>
#include <net/net_namespace.h>
union tcp_seq_and_ts_off {
    struct {
        u32 seq;
        u32 ts_off;
    };
    u64 hash64;
};
u32 secure_tcp_seq(__be32 saddr, __be32 daddr, __be16 sport, __be16 dport);
u32 secure_tcpv6_seq(const __be32 *saddr, const __be32 *daddr, __be16 sport, __be16 dport);
union tcp_seq_and_ts_off secure_tcp_seq_and_ts_off(const struct net *net, __be32 saddr, __be32 daddr, __be16 sport, __be16 dport);
union tcp_seq_and_ts_off secure_tcpv6_seq_and_ts_off(const struct net *net, const __be32 *saddr, const __be32 *daddr, __be16 sport, __be16 dport);
#endif
