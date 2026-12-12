/*
 * Stand-in for a device model stub domain: it makes one xenstore request
 * every few seconds, so xenstored checks its permissions (and its target)
 * while the test runs.
 */
#include <xtf.h>

const char test_title[] = "xenstore stub domain stand-in";

void test_main(void)
{
    unsigned long n;
    const char *val;

    if ( xenstore_init() )
        return xtf_error("xenstore_init failed\n");

    for ( n = 0; ; n++ )
    {
        unsigned int i;

        val = xenstore_read("name");
        printk("XSSTUB request %lu: name=%s\n", n, val ?: "(null)");
        for ( i = 0; i < 3000000; i++ )
            hypercall_yield();
    }
}
