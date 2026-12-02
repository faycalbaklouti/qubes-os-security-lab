#include <assert.h>
#include <pthread.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#define UNMAP_NOTIFY_CLEAR_BYTE 0x1
#define UNMAP_NOTIFY_SEND_EVENT 0x2

struct map_state {
	int notify_flags;
	bool being_removed[2];
	pthread_mutex_t map_lock;
	pthread_mutex_t priv_lock;
};

static struct map_state gmap;

static void *thread_unmap_notify(void *arg) {
	(void)arg;
	for (int i = 0; i < 1000; i++) {
#if PATCHED
		pthread_mutex_lock(&gmap.map_lock);
		gmap.notify_flags &= ~UNMAP_NOTIFY_CLEAR_BYTE;
		gmap.being_removed[0] = true;
		pthread_mutex_unlock(&gmap.map_lock);
#else
		gmap.notify_flags &= ~UNMAP_NOTIFY_CLEAR_BYTE;
		gmap.being_removed[0] = true;
#endif
	}
	return NULL;
}

static void *thread_ioctl_notify(void *arg) {
	(void)arg;
	for (int i = 0; i < 1000; i++) {
		pthread_mutex_lock(&gmap.priv_lock);
#if PATCHED
		pthread_mutex_lock(&gmap.map_lock);
		gmap.notify_flags = UNMAP_NOTIFY_CLEAR_BYTE | UNMAP_NOTIFY_SEND_EVENT;
		gmap.notify_flags = 0;
		pthread_mutex_unlock(&gmap.map_lock);
#else
		gmap.notify_flags = UNMAP_NOTIFY_CLEAR_BYTE | UNMAP_NOTIFY_SEND_EVENT;
		gmap.notify_flags = 0;
#endif
		pthread_mutex_unlock(&gmap.priv_lock);
	}
	return NULL;
}

int main(void) {
	pthread_mutex_init(&gmap.map_lock, NULL);
	pthread_mutex_init(&gmap.priv_lock, NULL);
	gmap.notify_flags = UNMAP_NOTIFY_CLEAR_BYTE | UNMAP_NOTIFY_SEND_EVENT;

	pthread_t t1, t2;
	pthread_create(&t1, NULL, thread_unmap_notify, NULL);
	pthread_create(&t2, NULL, thread_ioctl_notify, NULL);
	pthread_join(t1, NULL);
	pthread_join(t2, NULL);
	printf("W2-4-03-TSAN PASS\n");
	return 0;
}
