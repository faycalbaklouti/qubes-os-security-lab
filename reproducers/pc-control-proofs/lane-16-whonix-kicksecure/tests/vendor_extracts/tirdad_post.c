/*
    By Sirus Shahini
    ~cyn
*/

#include <linux/build_bug.h>
#include <linux/errno.h>
#include <linux/in6.h>
#include <linux/init.h>
#include <linux/kernel.h>
#include <linux/module.h>
#include <linux/string.h>
#include <linux/types.h>
#include <linux/random.h>
#include <linux/siphash.h>
#include <linux/livepatch.h>
#include <linux/version.h>
#include <net/net_namespace.h>
#include <net/netns/hash.h>
#include <net/secure_seq.h>

#ifdef COLORED_OUTP
#define CNORM				"\x1b[0m"
#define CRED				"\x1b[1;31m"
#define CGREEN				"\x1b[1;32m"
#else
#define CNORM				""
#define CRED				""
#define CGREEN				""
#endif

void _s_out(u8 err, char *fmt, ...);

int hook_init(void);
void hook_exit(void);


void _s_out(u8 err, char *fmt, ...){
	va_list argp;
	char msg_fmt[255];

	if (err){
		snprintf(msg_fmt, 255, CRED"[!] TIRDAD: "CNORM"%s\n", fmt);
	}else{
		snprintf(msg_fmt, 255, CGREEN"[-] TIRDAD: "CNORM"%s\n", fmt);
	}

	va_start(argp,fmt);
	vprintk(msg_fmt,argp);
	va_end(argp);
}

/* module/Makefile sets TIRDAD_HAS_SEQ_AND_TS_OFF to 1 or 0 whenever it can read
 * <net/secure_seq.h>; the version list (CVE-2026-23247 fixed releases) is only a
 * fallback for builds where the header was not visible. */
#if defined(TIRDAD_HAS_SEQ_AND_TS_OFF)
#if TIRDAD_HAS_SEQ_AND_TS_OFF
#define TIRDAD_USE_SEQ_AND_TS_OFF 1
#endif
#elif (LINUX_VERSION_CODE >= KERNEL_VERSION(6, 1, 191) && LINUX_VERSION_CODE < KERNEL_VERSION(6, 2, 0)) \
  || (LINUX_VERSION_CODE >= KERNEL_VERSION(6, 6, 160) && LINUX_VERSION_CODE < KERNEL_VERSION(6, 7, 0)) \
  || (LINUX_VERSION_CODE >= KERNEL_VERSION(6, 12, 94) && LINUX_VERSION_CODE < KERNEL_VERSION(6, 13, 0)) \
  || (LINUX_VERSION_CODE >= KERNEL_VERSION(6, 18, 17) && LINUX_VERSION_CODE < KERNEL_VERSION(6, 19, 0)) \
  || LINUX_VERSION_CODE >= KERNEL_VERSION(6, 19, 7)
#define TIRDAD_USE_SEQ_AND_TS_OFF 1
#endif

#ifndef TIRDAD_USE_SEQ_AND_TS_OFF

u32 secure_tcp_seq_hooked(__be32 , __be32 , __be16 , __be16 );
u32 secure_tcpv6_seq_hooked(const __be32 *, const __be32 *,__be16 , __be16 );
u32 get_isn(void);

u32 get_isn(void){
	u32 hash;
	get_random_bytes(((u8 *)&hash), sizeof(u32));
	return hash;
}

u32 secure_tcp_seq_hooked(__be32 saddr __always_unused,
	__be32 daddr __always_unused, __be16 sport __always_unused,
	__be16 dport __always_unused)
{
	return get_isn();
}


u32 secure_tcpv6_seq_hooked(const __be32 *saddr __always_unused,
	const __be32 *daddr __always_unused, __be16 sport __always_unused,
	__be16 dport __always_unused)
{
	return get_isn();
}

static_assert(__same_type(secure_tcp_seq, secure_tcp_seq_hooked), "v4 hook type mismatch");
static_assert(__same_type(secure_tcpv6_seq, secure_tcpv6_seq_hooked), "v6 hook type mismatch");

#define	V4_KERNEL_SYM	"secure_tcp_seq"
#define V4_HOOK_FUNC	secure_tcp_seq_hooked

#define	V6_KERNEL_SYM	"secure_tcpv6_seq"
#define V6_HOOK_FUNC	secure_tcpv6_seq_hooked

#else

static siphash_key_t tirdad_ts_secret __read_mostly;

union tcp_seq_and_ts_off
secure_tcp_seq_and_ts_off_hooked(const struct net *, __be32 , __be32 , __be16 , __be16 );
union tcp_seq_and_ts_off
secure_tcpv6_seq_and_ts_off_hooked(const struct net *, const __be32 *, const __be32 *,__be16 , __be16 );

union tcp_seq_and_ts_off
secure_tcp_seq_and_ts_off_hooked(const struct net *net, __be32 saddr, __be32 daddr,
	__be16 sport, __be16 dport)
{
	union tcp_seq_and_ts_off seq_ts;

	seq_ts.ts_off = 0;
	get_random_bytes(&seq_ts.seq, sizeof(seq_ts.seq));

	if (READ_ONCE(net->ipv4.sysctl_tcp_timestamps) == 1) {
		seq_ts.ts_off = (u32)siphash_4u32((__force u32)saddr,
			(__force u32)daddr,
			((__force u32)(__force u16)sport << 16) |
			(__force u32)(__force u16)dport,
			net_hash_mix(net), &tirdad_ts_secret);
	}

	return seq_ts;
}


union tcp_seq_and_ts_off
secure_tcpv6_seq_and_ts_off_hooked(const struct net *net, const __be32 *saddr, const __be32 *daddr,
	 __be16 sport, __be16 dport)
{
	const struct {
		struct in6_addr saddr;
		struct in6_addr daddr;
		__be16 sport;
		__be16 dport;
		u32 net_mix;
	} __aligned(SIPHASH_ALIGNMENT) combined = {
		.saddr = *(const struct in6_addr *)saddr,
		.daddr = *(const struct in6_addr *)daddr,
		.sport = sport,
		.dport = dport,
		.net_mix = net_hash_mix(net),
	};
	union tcp_seq_and_ts_off seq_ts;

	seq_ts.ts_off = 0;
	get_random_bytes(&seq_ts.seq, sizeof(seq_ts.seq));

	if (READ_ONCE(net->ipv4.sysctl_tcp_timestamps) == 1) {
		seq_ts.ts_off = (u32)siphash(&combined,
			offsetofend(typeof(combined), net_mix),
			&tirdad_ts_secret);
	}

	return seq_ts;
}

static_assert(__same_type(secure_tcp_seq_and_ts_off, secure_tcp_seq_and_ts_off_hooked), "v4 hook type mismatch");
static_assert(__same_type(secure_tcpv6_seq_and_ts_off, secure_tcpv6_seq_and_ts_off_hooked), "v6 hook type mismatch");

#define	V4_KERNEL_SYM	"secure_tcp_seq_and_ts_off"
#define V4_HOOK_FUNC	secure_tcp_seq_and_ts_off_hooked

#define	V6_KERNEL_SYM	"secure_tcpv6_seq_and_ts_off"
#define V6_HOOK_FUNC	secure_tcpv6_seq_and_ts_off_hooked

#endif

static struct klp_func funcs[] = {
 	{
		.old_name = V4_KERNEL_SYM,
		.new_func = V4_HOOK_FUNC,
	},
	{
		.old_name = V6_KERNEL_SYM,
		.new_func = V6_HOOK_FUNC,
	}, { }
};

static struct klp_object objs[] = {
	{
	.funcs = funcs,
	}, { }
};

static struct klp_patch patch = {
	.mod = THIS_MODULE,
	.objs = objs,
};

int hook_init(void){
	int ret;
#if !IS_ENABLED(CONFIG_IPV6)

	/*
	 *	A fail-safe for an extremely unlikely situation.
	 *	If you have a strange custom kernel without IPv6 support,
	 *	revert to the older versions of tirdad (like commit: 1742ca6).
	*/

	_s_out(1,"IPv6 is not supported in your system.");
	return -EOPNOTSUPP;
#endif

	/*
	 *	Ensure RNG is initialized
	 */

	ret = wait_for_random_bytes();
	if (ret){
		_s_out(1,"FATAL: Can't get random bytes from kernel.");
		return ret;
	}

#ifdef TIRDAD_USE_SEQ_AND_TS_OFF
	get_random_bytes(&tirdad_ts_secret, sizeof(tirdad_ts_secret));
#endif

	/*
	 *	Install the hooks
	 */

	_s_out(0, "Installing ISN hooks...");
	ret = klp_enable_patch(&patch);
	if (!ret){
		_s_out(0, "Hooks ready.");
		return 0;
	}
	else{
		_s_out(1, "Installation failed");
		return ret;
	}
}

void hook_exit(void){
#ifdef TIRDAD_USE_SEQ_AND_TS_OFF
	memzero_explicit(&tirdad_ts_secret, sizeof(tirdad_ts_secret));
#endif
	_s_out(0,"Removed hooks. Exiting normally.");
}

module_init(hook_init);
module_exit(hook_exit);

MODULE_LICENSE("GPL");
MODULE_AUTHOR("Sirus Shahini <sirus.shahini@gmail.com>");
MODULE_DESCRIPTION("Tirdad hook for TCP ISN generator");
MODULE_INFO(livepatch, "Y");
