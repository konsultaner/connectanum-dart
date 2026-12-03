#include <stdint.h>
#include <stdlib.h>

/* Keep the real library as a dependency for all unmodified runtime bindings. */
extern int32_t ct_poll_connection(int32_t listener_id);
void *fixture_native_dependency = (void *)&ct_poll_connection;

static uint64_t counters[10];
static uint8_t *active;
static int32_t active_length;
static uint32_t mode;
static int32_t rejection;

void fixture_reset(uint32_t next_mode, int32_t rejected_code) {
    mode = next_mode;
    rejection = rejected_code;
    for (size_t i = 0; i < 10; ++i) counters[i] = 0;
}

uint64_t fixture_stat(uint32_t index) {
    return index < 10 ? counters[index] : UINT64_MAX;
}

uint8_t *ct_outbound_buffer_alloc(int32_t length) {
    ++counters[0];
    if (mode == 1) return NULL;
    if (active != NULL || length <= 0) {
        ++counters[5];
        return NULL;
    }
    active = calloc(length, 1);
    if (active != NULL) {
        active_length = length;
        ++counters[4];
    }
    return active;
}

static int32_t consume(uint8_t *pointer, int32_t length) {
    if (pointer == NULL || pointer != active || length != active_length) {
        ++counters[5];
        return -1;
    }
    free(active);
    active = NULL;
    active_length = 0;
    --counters[4];
    return 0;
}

int32_t ct_outbound_buffer_free(uint8_t *pointer, int32_t length) {
    ++counters[1];
    counters[9] = length;
    return consume(pointer, length);
}

int32_t ct_send_message_owned(int32_t connection, uint8_t *pointer,
                              int32_t length) {
    ++counters[2];
    counters[6] = length;
    counters[7] = connection;
    if (pointer == active && length == active_length) {
        for (int32_t i = 0; i < length; ++i) counters[8] += pointer[i];
    }
    ++counters[3];
    int32_t result = consume(pointer, length);
    if (result != 0) return result;
    return mode == 2 ? rejection : 0;
}
