#include <assert.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define PAGE_SIZE 4096UL
#define container_of(ptr, type, member) \
	((type *)((char *)(ptr) - __builtin_offsetof(type, member)))

struct list_head { struct list_head *next, *prev; };
static inline void INIT_LIST_HEAD(struct list_head *h) { h->next = h; h->prev = h; }
static inline int list_empty(const struct list_head *h) { return h->next == h; }
static inline void list_add_tail(struct list_head *n, struct list_head *head) {
	struct list_head *prev = head->prev;
	n->next = head; n->prev = prev;
	prev->next = n; head->prev = n;
}
static inline void list_del(struct list_head *e) {
	e->prev->next = e->next;
	e->next->prev = e->prev;
	e->next = (struct list_head *)0xdead000000000100ULL;
	e->prev = (struct list_head *)0xdead000000000122ULL;
}

struct gntalloc_gref {
	struct list_head next_gref;
	struct list_head next_file;
	void *page;
	uint64_t file_index;
	unsigned int users;
	uint32_t gref_id;
};

struct gntalloc_file_private_data {
	struct list_head list;
	uint64_t index;
};

struct gntalloc_vma_private_data {
#if !PATCHED
	struct gntalloc_gref *gref;
	int users;
	int count;
#else
	int users;
	int count;
	struct gntalloc_gref *grefs[];
#endif
};

struct vm_area_struct {
	struct gntalloc_vma_private_data *vm_private_data;
};

static struct list_head gref_list = { &gref_list, &gref_list };
static int gref_size = 0;

static void __del_gref(struct gntalloc_gref *gref) {
	free(gref->page);
	gref_size--;
	list_del(&gref->next_gref);
	free(gref);
}

static struct gntalloc_gref *alloc_one(struct gntalloc_file_private_data *priv, uint32_t id) {
	struct gntalloc_gref *g = calloc(1, sizeof(*g));
	assert(g);
	g->users = 1;
	g->file_index = priv->index;
	priv->index += PAGE_SIZE;
	g->page = calloc(1, PAGE_SIZE);
	g->gref_id = id;
	gref_size++;
	list_add_tail(&g->next_gref, &gref_list);
	list_add_tail(&g->next_file, &priv->list);
	return g;
}

static struct gntalloc_gref *find_grefs(struct gntalloc_file_private_data *priv,
					uint64_t index, uint32_t count) {
	struct gntalloc_gref *rv = NULL;
	for (struct list_head *p = priv->list.next; p != &priv->list; p = p->next) {
		struct gntalloc_gref *gref = container_of(p, struct gntalloc_gref, next_file);
		if (gref->file_index == index && !rv)
			rv = gref;
		if (rv) {
			if (gref->file_index != index)
				return NULL;
			index += PAGE_SIZE;
			if (--count == 0)
				return rv;
		}
	}
	return NULL;
}

static int gntalloc_mmap(struct gntalloc_file_private_data *priv,
			 struct vm_area_struct *vma, uint64_t pgoff, int count) {
	struct gntalloc_gref *gref = find_grefs(priv, pgoff << 12, (uint32_t)count);
	if (!gref) return -1;
#if !PATCHED
	struct gntalloc_vma_private_data *vm_priv = calloc(1, sizeof(*vm_priv));
	vm_priv->gref = gref;
#else
	struct gntalloc_vma_private_data *vm_priv =
		calloc(1, sizeof(*vm_priv) + (size_t)count * sizeof(struct gntalloc_gref *));
#endif
	vm_priv->users = 1;
	vm_priv->count = count;
	vma->vm_private_data = vm_priv;
	for (int i = 0; i < count; i++) {
#if PATCHED
		vm_priv->grefs[i] = gref;
#endif
		gref->users++;
		gref = container_of(gref->next_file.next, struct gntalloc_gref, next_file);
	}
	return 0;
}

static void gntalloc_vma_close(struct vm_area_struct *vma) {
	struct gntalloc_vma_private_data *priv = vma->vm_private_data;
	if (!priv) return;
	priv->users--;
	if (priv->users == 0) {
#if !PATCHED
		struct gntalloc_gref *gref = priv->gref;
		for (int i = 0; i < priv->count; i++) {
			gref->users--;
			struct gntalloc_gref *next =
				container_of(gref->next_gref.next, struct gntalloc_gref, next_gref);
			if (gref->users == 0)
				__del_gref(gref);
			gref = next;
		}
#else
		for (int i = 0; i < priv->count; i++) {
			struct gntalloc_gref *gref = priv->grefs[i];
			gref->users--;
			if (gref->users == 0)
				__del_gref(gref);
		}
#endif
		free(priv);
	}
}

static void gntalloc_release(struct gntalloc_file_private_data *priv) {
	while (!list_empty(&priv->list)) {
		struct gntalloc_gref *gref =
			container_of(priv->list.next, struct gntalloc_gref, next_file);
		list_del(&gref->next_file);
		gref->users--;
		if (gref->users == 0)
			__del_gref(gref);
	}
}

int main(void) {
	struct gntalloc_file_private_data fdA = {0}, fdB = {0};
	INIT_LIST_HEAD(&fdA.list);
	INIT_LIST_HEAD(&fdB.list);

	/* Interleave fdA(A0), fdB(B0), fdA(A1) on global gref_list */
	alloc_one(&fdA, 100);
	alloc_one(&fdB, 200);
	alloc_one(&fdA, 101);

	/* fdA maps [A0, A1] (contiguous in fdA->list) and unmaps */
	struct vm_area_struct vmaA = {0};
	assert(gntalloc_mmap(&fdA, &vmaA, 0, 2) == 0);
	gntalloc_vma_close(&vmaA);

	/* Now fdB closes: pre-fix hits ASan heap-use-after-free on B0! */
	gntalloc_release(&fdB);
	gntalloc_release(&fdA);
	assert(gref_size == 0 && list_empty(&gref_list));
	printf("W2-4-01 PASS (gref_size=%d)\n", gref_size);
	return 0;
}
