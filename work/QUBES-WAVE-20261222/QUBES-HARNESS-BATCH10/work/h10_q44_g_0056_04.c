#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <assert.h>
#include "qubesdb.h"
#include "qubesdb_internal.h"

struct watch_rec {
    int id;
    const char *watch_path;
    int fired_count;
    char last_path[QDB_MAX_PATH];
};

static struct watch_rec recs[4];

static int on_watch_notify(struct client *c, char *path, size_t path_len) {
    struct watch_rec *r = (struct watch_rec *)c;
    r->fired_count++;
    size_t n = path_len < sizeof(r->last_path) - 1 ? path_len : sizeof(r->last_path) - 1;
    memcpy(r->last_path, path, n);
    r->last_path[n] = '\0';
    return 1;
}

int main(void) {
    struct qubesdb *db = qubesdb_init(on_watch_notify);
    assert(db != NULL);

    const char *wpaths[4] = {
        "/",
        "/qubes-usb-devices",
        "/qubes-usb-devices/1-1",
        "/audio-input-request/",
    };
    for (int i = 0; i < 4; i++) {
        recs[i].id = i;
        recs[i].watch_path = wpaths[i];
        recs[i].fired_count = 0;
        recs[i].last_path[0] = '\0';
        assert(qubesdb_add_watch(db, (char *)wpaths[i], (struct client *)&recs[i]) == 1);
    }

    assert(qubesdb_write(db, "/qubes-usb-devices", "1", 1) == 1);
    assert(qubesdb_write(db, "/qubes-usb-devices/1-1/desc", "usb", 3) == 1);
    assert(qubesdb_write(db, "/audio-input-request/work", "1", 1) == 1);

    int rm_ret = qubesdb_remove(db, "/");
    int fired_any = qubesdb_fire_watches(db, "/");

    int s1 = qubesdb_search(db, "/qubes-usb-devices", 1) != NULL;
    int s2 = qubesdb_search(db, "/qubes-usb-devices/1-1/desc", 1) != NULL;
    int s3 = qubesdb_search(db, "/audio-input-request/work", 1) != NULL;

    printf("RM_ROOT_RET=%d FIRE_WATCHES_RET=%d REMAINING_ENTRIES=(usb=%d,usb_desc=%d,audio=%d)\n",
           rm_ret, fired_any, s1, s2, s3);
    for (int i = 0; i < 4; i++) {
        printf("WATCH[%d] path=%-24s | fired_count=%d | last_path=%s\n",
               i, recs[i].watch_path, recs[i].fired_count, recs[i].last_path);
    }

    fflush(stdout);
    for (int i = 0; i < 4; i++) qubesdb_remove_watch(db, (char *)wpaths[i], (struct client *)&recs[i]);
    qubesdb_destroy(db);
    return 0;
}
