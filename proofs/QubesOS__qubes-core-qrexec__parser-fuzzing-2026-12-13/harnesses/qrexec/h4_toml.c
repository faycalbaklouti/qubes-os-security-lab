/*
 * qrexec-fuzz H4: qubes_toml_config_parse() (per-service rpc-config files read
 * by qrexec-agent and dom0's qrexec-client) on arbitrary file contents.
 */
#include "fuzz.h"
#include <sys/mman.h>
#include "libqrexec-utils.h"
#include "private.h"

static int memfd = -1;
static char path[64];

int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size)
{
    if (memfd < 0) {
        memfd = memfd_create("u21toml", 0);
        if (memfd < 0)
            abort();
        snprintf(path, sizeof(path), "/proc/self/fd/%d", memfd);
    }
    if (ftruncate(memfd, 0) || (size && pwrite(memfd, data, size, 0) != (ssize_t)size))
        abort();
    bool wait_for_session = false, send_descriptor = true;
    bool exit_service_eof = false, exit_client_eof = false;
    char *user = NULL;
    int r = qubes_toml_config_parse(path, &wait_for_session, &user, &send_descriptor,
                                    &exit_service_eof, &exit_client_eof);
    if (r == 1 && user && strlen(user) > size)
        u21_fail("toml: force-user longer than the whole file");
    free(user);
    return 0;
}
