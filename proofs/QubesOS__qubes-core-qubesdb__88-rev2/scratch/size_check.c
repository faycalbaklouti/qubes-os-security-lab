/* Scratch check (not part of the PR): db->size returns to 0 after every
 * mutation is undone, and tracks overwrite, shrink, empty values and dir rm. */
#include <stdio.h>
#include <string.h>
#include <qubesdb.h>
#include "qubesdb_internal.h"

static int fails;
#define CHECK(cond) do { if (!(cond)) { printf("FAIL line %d: %s (size=%zu)\n", __LINE__, #cond, db->size); fails++; } } while (0)

int main(void) {
    struct qubesdb *db = qubesdb_init(NULL);
    const size_t e = sizeof(struct qubesdb_entry);
    char buf[3000];
    char path[QDB_MAX_PATH];
    int i;

    memset(buf, 'x', sizeof(buf));
    CHECK(db->size == 0);
    qubesdb_write(db, "/a", buf, 10);
    CHECK(db->size == e + 10);
    qubesdb_write(db, "/a", buf, 3000);          /* overwrite, grow */
    CHECK(db->size == e + 3000);
    qubesdb_write(db, "/a", buf, 0);             /* overwrite, empty */
    CHECK(db->size == e);
    qubesdb_write(db, "/d/x", buf, 5);
    qubesdb_write(db, "/d/y", buf, 7);
    CHECK(db->size == 3 * e + 12);
    CHECK(qubesdb_remove(db, "/d/"));            /* dir remove */
    CHECK(db->size == e);
    CHECK(!qubesdb_remove(db, "/nope"));         /* no-op remove */
    CHECK(db->size == e);
    CHECK(qubesdb_remove(db, "/a"));
    CHECK(db->size == 0);
    CHECK(!qubesdb_write(db, "/bad/", buf, 1));  /* refused by insert */
    CHECK(db->size == 0);
    for (i = 0; i < 1000; i++) {
        snprintf(path, sizeof(path), "/l3/%d", i);
        qubesdb_write(db, path, buf, i % 3001);
    }
    CHECK(qubesdb_remove(db, "/l3/"));
    CHECK(db->size == 0);
    qubesdb_destroy(db);
    printf("%s\n", fails ? "FAILED" : "size accounting OK");
    return fails != 0;
}
