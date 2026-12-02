#include <assert.h>
#include <pthread.h>
#include <stdatomic.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

struct list_head { struct list_head *next, *prev; };
static inline void INIT_LIST_HEAD(struct list_head *h) { h->next = h; h->prev = h; }
static inline void list_add(struct list_head *n, struct list_head *h) {
	n->next = h->next; n->prev = h; h->next->prev = n; h->next = n;
}
static inline void list_del(struct list_head *e) {
	e->prev->next = e->next; e->next->prev = e->prev;
}

struct gntdev_dmabuf {
	struct list_head next;
	int fd;
	int nr_pages;
	uint32_t *refs;
};

struct gntdev_dmabuf_priv {
	struct list_head imp_list;
	pthread_mutex_t lock;
};

static struct gntdev_dmabuf_priv gpriv;
static atomic_int stage = 0;

static void dmabuf_imp_free_storage(struct gntdev_dmabuf *d) {
	free(d->refs);
	free(d);
}

static int dmabuf_imp_release(struct gntdev_dmabuf_priv *priv, int fd) {
	struct gntdev_dmabuf *found = NULL;
	pthread_mutex_lock(&priv->lock);
	for (struct list_head *p = priv->imp_list.next; p != &priv->imp_list; p = p->next) {
		struct gntdev_dmabuf *d = (struct gntdev_dmabuf *)p;
		if (d->fd == fd) {
			list_del(&d->next);
			found = d;
			break;
		}
	}
	pthread_mutex_unlock(&priv->lock);
	if (!found) return -2;
	dmabuf_imp_free_storage(found);
	return 0;
}

static void *releaser_thread(void *arg) {
	(void)arg;
	while (atomic_load(&stage) < 1) {}
	dmabuf_imp_release(&gpriv, 42);
	atomic_store(&stage, 2);
	return NULL;
}

int main(void) {
	INIT_LIST_HEAD(&gpriv.imp_list);
	pthread_mutex_init(&gpriv.lock, NULL);

	pthread_t th;
	pthread_create(&th, NULL, releaser_thread, NULL);

	/* Simulate dmabuf_imp_to_refs() + gntdev_ioctl_dmabuf_imp_to_refs() */
	struct gntdev_dmabuf *d = calloc(1, sizeof(*d));
	d->fd = 42;
	d->nr_pages = 16;
	d->refs = calloc(16, sizeof(uint32_t));
	for (int i = 0; i < 16; i++) d->refs[i] = 1000u + (uint32_t)i;

#if !PATCHED
	/* Pre-fix: published on imp_list BEFORE copy_to_user() */
	pthread_mutex_lock(&gpriv.lock);
	list_add(&d->next, &gpriv.imp_list);
	pthread_mutex_unlock(&gpriv.lock);
#endif

	/* Deterministic race window (equivalent to userfaultfd stall before copy_to_user) */
	atomic_store(&stage, 1);
	while (atomic_load(&stage) < 2) {}

	/* copy_to_user(u->refs, d->refs, ...): ASan heap-use-after-free in pre-fix! */
	uint32_t user_buf[16];
	memcpy(user_buf, d->refs, sizeof(user_buf));
	assert(user_buf[0] == 1000u && user_buf[15] == 1015u);

#if PATCHED
	/* Post-fix: publish to imp_list ONLY AFTER copy_to_user() completes */
	pthread_mutex_lock(&gpriv.lock);
	list_add(&d->next, &gpriv.imp_list);
	pthread_mutex_unlock(&gpriv.lock);
#endif

	pthread_join(th, NULL);
	dmabuf_imp_release(&gpriv, 42);
	printf("W2-4-04 PASS\n");
	return 0;
}
