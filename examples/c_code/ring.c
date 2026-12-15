/* A ring of bytes, kept in C memory: the C side of ring.primer.
 *
 * Primer has no type for an address, so no pointer leaves this file. A ring is known to Primer by a
 * number, its place in the table below, and each function looks the ring up again. A number that names
 * no ring gets an answer that says so, and never a pointer that leads nowhere. */
#include "primer.h"
#include <stdlib.h>
#include <string.h>

struct ring { uint8_t *data; int64_t size, start, count; };

static struct ring *rings[64];

static struct ring *ring_of(int64_t number) {
    if (number < 1 || number > 64) return NULL;
    return rings[number - 1];
}

/* The number of a new ring that holds up to `size` bytes, or 0 if there cannot be one. */
int64_t ring_new(int64_t size) {
    if (size < 1 || size > 1 << 20) return 0;
    for (int64_t i = 0; i < 64; i++) {
        if (rings[i] != NULL) continue;
        struct ring *made = malloc(sizeof *made);
        if (made == NULL) return 0;
        made->data = malloc((size_t)size);
        if (made->data == NULL) { free(made); return 0; }
        made->size = size;
        made->start = 0;
        made->count = 0;
        rings[i] = made;
        return i + 1;
    }
    return 0;
}

/* Adds as many of the bytes as there is room for, and says how many that was. -1 if there is no such ring. */
int64_t ring_put(int64_t number, const uint8_t *data, int64_t length) {
    struct ring *ring = ring_of(number);
    if (ring == NULL) return -1;
    int64_t taken = 0;
    while (taken < length && ring->count < ring->size) {
        ring->data[(ring->start + ring->count) % ring->size] = data[taken];
        ring->count++;
        taken++;
    }
    return taken;
}

/* Takes out up to `count` bytes, the oldest first. The bytes are made with malloc, and Primer frees them. */
struct primer_bytes ring_take(int64_t number, int64_t count) {
    struct primer_bytes out = {NULL, 0};
    struct ring *ring = ring_of(number);
    if (ring == NULL || count < 1) return out;
    if (count > ring->count) count = ring->count;
    if (count == 0) return out;
    out.data = malloc((size_t)count);
    if (out.data == NULL) return out;
    for (int64_t i = 0; i < count; i++) out.data[i] = ring->data[(ring->start + i) % ring->size];
    out.length = count;
    ring->start = (ring->start + count) % ring->size;
    ring->count -= count;
    return out;
}

/* How many bytes are in the ring, or -1 if there is no such ring. */
int64_t ring_count(int64_t number) {
    struct ring *ring = ring_of(number);
    return ring == NULL ? -1 : ring->count;
}

/* How many more bytes the ring has room for, or -1 if there is no such ring. */
int64_t ring_room(int64_t number) {
    struct ring *ring = ring_of(number);
    return ring == NULL ? -1 : ring->size - ring->count;
}

/* Gives the ring's memory back. Its number can then be given to a new ring. */
void ring_free(int64_t number) {
    struct ring *ring = ring_of(number);
    if (ring == NULL) return;
    free(ring->data);
    free(ring);
    rings[number - 1] = NULL;
}
