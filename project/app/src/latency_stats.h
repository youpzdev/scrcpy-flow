#ifndef SC_LATENCY_STATS_H
#define SC_LATENCY_STATS_H

#include "common.h"

#include <stdbool.h>
#include <stddef.h>

#include "util/tick.h"

enum sc_latency_stage {
    SC_LATENCY_STAGE_DECODE,
    SC_LATENCY_STAGE_PRESENT,
    SC_LATENCY_STAGE_TOTAL,
    SC_LATENCY_STAGE_COUNT,
};

struct sc_latency_stats {
    sc_tick *samples[SC_LATENCY_STAGE_COUNT];
    size_t capacity;
    size_t stored;
    unsigned shown;
    unsigned skipped;
    unsigned dropped;
};

bool
sc_latency_stats_init(struct sc_latency_stats *stats, size_t capacity);

void
sc_latency_stats_destroy(struct sc_latency_stats *stats);

void
sc_latency_stats_reset(struct sc_latency_stats *stats);

void
sc_latency_stats_add(struct sc_latency_stats *stats, sc_tick decode,
                     sc_tick present);

void
sc_latency_stats_add_skipped(struct sc_latency_stats *stats, unsigned count);

int
sc_latency_stats_format(struct sc_latency_stats *stats, const char *prefix,
                        char *buf, size_t size);

#endif
