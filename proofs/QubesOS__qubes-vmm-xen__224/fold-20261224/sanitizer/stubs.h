#ifndef VCHAN_TEST_STUBS_H
#define VCHAN_TEST_STUBS_H

enum fault {
    FAIL_NONE,
    FAIL_EVT_OPEN,
    FAIL_EVT_BIND,
    FAIL_GNT_OPEN,
    FAIL_GNT_RING,
    FAIL_GNT_READ,
    FAIL_GNT_WRITE,
    FAIL_XS_OPEN,
    FAIL_XS_TX,
    FAIL_CLI_XS_READ,
    FAIL_CLI_EVT_BIND,
    FAIL_CLI_MAP_RING,
};

extern int fault;
extern int unshare_ok;
extern int unshare_bad;
extern int share_pages_calls;
int live_regions(void);

#endif
