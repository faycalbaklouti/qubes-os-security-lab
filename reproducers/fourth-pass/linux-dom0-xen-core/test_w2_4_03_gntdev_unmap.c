#include <assert.h>
#include <pthread.h>
#include <stdatomic.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define UNMAP_NOTIFY_CLEAR_BYTE 0x1
#define UNMAP_NOTIFY_SEND_EVENT 0x2

struct gntdev_grant_map;
struct gntab_unmap_queue_data {
	bool queued;
	int offset;
	int count;
	struct gntdev_grant_map *data;
	void (*done)(int, struct gntab_unmap_queue_data *);
};

struct gntdev_grant_map {
	int count;
	bool *being_removed;
	int *unmap_counts;
	int notify_flags;
	int notify_event;
	atomic_int users;
	atomic_int live_grants;
#if PATCHED
	pthread_mutex_t lock;
#else
	struct gntab_unmap_queue_data unmap_data;
#endif
};

static struct gntab_unmap_queue_data *pending_queue[16];
static int pending_n = 0;

static void mock_unmap_async(struct gntab_unmap_queue_data *item) {
	/* Catch re-initializing / re-queuing an already-queued delayed_work! */
	if (item->queued) {
		fprintf(stderr, "FATAL: in-flight unmap_data re-initialized while queued (offset=%d)\n",
			item->offset);
		abort();
	}
	item->queued = true;
	pending_queue[pending_n++] = item;
}

static void __unmap_grant_pages_done(int res, struct gntab_unmap_queue_data *data) {
	(void)res;
	struct gntdev_grant_map *map = data->data;
	for (int i = 0; i < data->count; i++)
		map->unmap_counts[data->offset + i]++;
	atomic_fetch_sub(&map->live_grants, data->count);
	data->queued = false;
#if PATCHED
	free(data);
#endif
	atomic_fetch_sub(&map->users, 1);
}

static void __unmap_grant_pages(struct gntdev_grant_map *map, int offset, int pages) {
#if PATCHED
	struct gntab_unmap_queue_data *d = calloc(1, sizeof(*d));
	assert(d);
#else
	struct gntab_unmap_queue_data *d = &map->unmap_data;
#endif
	d->offset = offset;
	d->count = pages;
	d->data = map;
	d->done = __unmap_grant_pages_done;
	atomic_fetch_add(&map->users, 1);
	mock_unmap_async(d);
}

static void unmap_grant_pages(struct gntdev_grant_map *map, int offset, int pages) {
	if (atomic_load(&map->live_grants) == 0)
		return;
	while (pages) {
#if PATCHED
		pthread_mutex_lock(&map->lock);
#endif
		while (pages && map->being_removed[offset]) {
			offset++;
			pages--;
		}
		int range = 0;
		while (range < pages) {
			if (map->being_removed[offset + range])
				break;
			map->being_removed[offset + range] = true;
			range++;
		}
#if PATCHED
		pthread_mutex_unlock(&map->lock);
#endif
		if (range)
			__unmap_grant_pages(map, offset, range);
		offset += range;
		pages -= range;
	}
}

int main(void) {
	struct gntdev_grant_map *map = calloc(1, sizeof(*map));
	map->count = 3;
	map->being_removed = calloc(3, sizeof(bool));
	map->unmap_counts = calloc(3, sizeof(int));
	atomic_init(&map->users, 1);
	atomic_init(&map->live_grants, 2);
#if PATCHED
	pthread_mutex_init(&map->lock, NULL);
#endif
	/* Page 1 already removed (hole), pages 0 and 2 remain live & pinned */
	map->being_removed[1] = true;

	/* Unmapping [0, 3) submits TWO async batches [0,1) and [2,1) */
	unmap_grant_pages(map, 0, 3);

	/* Drain async queue */
	assert(pending_n == 2);
	for (int i = 0; i < pending_n; i++)
		pending_queue[i]->done(0, pending_queue[i]);

	assert(map->unmap_counts[0] == 1 && map->unmap_counts[1] == 0 && map->unmap_counts[2] == 1);
	assert(atomic_load(&map->live_grants) == 0);
	assert(atomic_load(&map->users) == 1);
	free(map->being_removed);
	free(map->unmap_counts);
	free(map);
	printf("W2-4-03 PASS\n");
	return 0;
}
