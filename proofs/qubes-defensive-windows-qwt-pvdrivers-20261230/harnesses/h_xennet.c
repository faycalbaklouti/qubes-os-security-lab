/*
 * Source-bound test for __TransmitterHash() in transmitter.c (xennet), cut out
 * of the file at the base commit and at the patched commit (SRC_INC), with the
 * hash types of vif_interface.h (HDR_INC).
 *
 * The caller of the real function passes a XENVIF_PACKET_HASH on its stack that
 * it does not clear, so the harness fills the structure with a pattern first.
 *
 * Run:  ./h_xennet CASE      (one case per process)
 */
#include "winshim.h"

typedef struct _NET_BUFFER_LIST
{
    int hash_function;
    int hash_type;
    ULONG hash_value;
} NET_BUFFER_LIST, *PNET_BUFFER_LIST;

#define NET_BUFFER_LIST_GET_HASH_FUNCTION(nbl) ((nbl)->hash_function)
#define NET_BUFFER_LIST_GET_HASH_TYPE(nbl) ((nbl)->hash_type)
#define NET_BUFFER_LIST_GET_HASH_VALUE(nbl) ((nbl)->hash_value)
#define NdisHashFunctionToeplitz 1
#define NDIS_HASH_IPV4 0x100
#define NDIS_HASH_TCP_IPV4 0x200
#define NDIS_HASH_IPV6 0x400
#define NDIS_HASH_TCP_IPV6 0x800

#include HDR_INC

#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wsign-compare"
#include SRC_INC
#pragma GCC diagnostic pop

static void hash_of(int function, int type, ULONG value, XENVIF_PACKET_HASH *hash)
{
    NET_BUFFER_LIST nbl = { function, type, value };

    memset(hash, STACK_PATTERN, sizeof(*hash));
    __TransmitterHash(&nbl, hash);
}

static int case_no_hash_has_type_none(void)
{
    XENVIF_PACKET_HASH hash;

    hash_of(0, 0, 0, &hash);

    CHECK(hash.Algorithm == XENVIF_PACKET_HASH_ALGORITHM_NONE, "a packet with no hash has no hash algorithm");
    CHECK(hash.Type == XENVIF_PACKET_HASH_TYPE_NONE, "a packet with no hash has the hash type none");
    return harness_finish();
}

static int case_tcp_ipv4_hash(void)
{
    XENVIF_PACKET_HASH hash;

    hash_of(NdisHashFunctionToeplitz, NDIS_HASH_TCP_IPV4, 0x12345678, &hash);

    CHECK(hash.Algorithm == XENVIF_PACKET_HASH_ALGORITHM_TOEPLITZ, "the Toeplitz algorithm is passed on");
    CHECK(hash.Type == XENVIF_PACKET_HASH_TYPE_IPV4_TCP, "the type IPv4 and TCP is passed on");
    CHECK(hash.Value == 0x12345678, "the hash value is passed on");
    return harness_finish();
}

int main(int argc, char **argv)
{
    static const struct
    {
        const char *name;
        int (*run)(void);
    } cases[] = {
        { "no_hash_has_type_none", case_no_hash_has_type_none },
        { "tcp_ipv4_hash", case_tcp_ipv4_hash },
    };

    for (size_t i = 0; argc > 1 && i < ARRAYSIZE(cases); i++)
    {
        if (strcmp(argv[1], cases[i].name) == 0)
        {
            printf("[%s] case %s\n", VARIANT_NAME, cases[i].name);
            return cases[i].run();
        }
    }

    fprintf(stderr, "usage: %s CASE\n", argv[0]);
    return 2;
}
