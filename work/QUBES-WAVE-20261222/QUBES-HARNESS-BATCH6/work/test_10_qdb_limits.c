#include <stdio.h>
#include <string.h>
#include <qubesdb.h>

int main(void) {
    printf("C_QUOTED_LIMITS: QDB_MAX_PATH=%d (max_valid_strlen=%d) QDB_MAX_DATA=%d (max_valid_datalen=%d)\n",
           QDB_MAX_PATH, QDB_MAX_PATH - 1, QDB_MAX_DATA, QDB_MAX_DATA - 1);
    return (QDB_MAX_PATH == 64 && QDB_MAX_DATA == 3072) ? 0 : 1;
}
