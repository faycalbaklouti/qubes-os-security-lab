#include <stdlib.h>
#include <string.h>
#include <qubesdb-client.h>

struct qdb_handle { int dummy; };

qdb_handle_t qdb_open(char *vmname) {
    (void)vmname;
    static struct qdb_handle h = { 1 };
    return &h;
}

void qdb_close(qdb_handle_t h) {
    (void)h;
}

char *qdb_read(qdb_handle_t h, char *path, unsigned int *len) {
    (void)h;
    if (path && strcmp(path, "/vm-config/log-backend") == 0) {
        const char *v = getenv("MOCK_LOG_BACKEND");
        if (!v)
            return NULL;
        char *dup = strdup(v);
        if (dup && len)
            *len = (unsigned int)strlen(dup);
        return dup;
    }
    return NULL;
}
