#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <libxenvchan.h>

#include "stubs.h"

struct scenario {
    const char *name;
    int fail;
    size_t left;
    size_t right;
    int expect_null;
    int client;
};

static const struct scenario scenarios[] = {
    { "evt-open",  FAIL_EVT_OPEN,  65536, 65536, 1, 0 },
    { "evt-bind",  FAIL_EVT_BIND,  65536, 65536, 1, 0 },
    { "gnt-open",  FAIL_GNT_OPEN,  65536, 65536, 1, 0 },
    { "gnt-ring",  FAIL_GNT_RING,  65536, 65536, 1, 0 },
    { "gnt-read",  FAIL_GNT_READ,  65536, 65536, 1, 0 },
    { "gnt-write", FAIL_GNT_WRITE, 65536, 65536, 1, 0 },
    { "xs-open",   FAIL_XS_OPEN,   65536, 65536, 1, 0 },
    { "xs-tx",     FAIL_XS_TX,     65536, 65536, 1, 0 },
    { "ok",        FAIL_NONE,      65536, 65536, 0, 0 },
    { "ok-big",    FAIL_NONE,    1048576, 1048576, 0, 0 },
    { "ok-inpage", FAIL_NONE,       1024, 2048, 0, 0 },
    { "cli-xs",    FAIL_CLI_XS_READ,  0, 0, 1, 1 },
    { "cli-evt",   FAIL_CLI_EVT_BIND, 0, 0, 1, 1 },
    { "cli-map",   FAIL_CLI_MAP_RING, 0, 0, 1, 1 },
};

int main(int argc, char **argv)
{
    if (argc != 2) {
        fprintf(stderr, "usage: %s <scenario>\n", argv[0]);
        return 2;
    }
    const struct scenario *s = NULL;
    for (size_t i = 0; i < sizeof(scenarios) / sizeof(scenarios[0]); i++)
        if (strcmp(scenarios[i].name, argv[1]) == 0)
            s = &scenarios[i];
    if (!s) {
        fprintf(stderr, "unknown scenario %s\n", argv[1]);
        return 2;
    }
    fault = s->fail;
    printf("scenario=%s left=%zu right=%zu\n", s->name, s->left, s->right);
    fflush(stdout);
    const char *path = "/local/domain/0/data/vchan/test";
    struct libxenvchan *ctrl = s->client ?
        libxenvchan_client_init(NULL, 1, path) :
        libxenvchan_server_init(NULL, 1, path, s->left, s->right);
    printf("init_result=%s unshare_ok=%d unshare_bad=%d share_pages_calls=%d live_regions=%d\n",
           ctrl ? "non-NULL" : "NULL", unshare_ok, unshare_bad,
           share_pages_calls, live_regions());
    if (ctrl)
        libxenvchan_close(ctrl);
    printf("after_close unshare_ok=%d unshare_bad=%d live_regions=%d\n",
           unshare_ok, unshare_bad, live_regions());
    int ok = (s->expect_null ? ctrl == NULL : ctrl != NULL) &&
             unshare_bad == 0 && live_regions() == 0;
    printf("RESULT %s\n", ok ? "PASS" : "FAIL");
    return ok ? 0 : 1;
}
