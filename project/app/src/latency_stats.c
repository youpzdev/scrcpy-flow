#include "latency_stats.h"

#include <stdio.h>
#include <stdlib.h>

#include "util/log.h"

bool
sc_latency_stats_init(struct sc_latency_stats *stats, size_t capacity) {
    if (!capacity) {
        LOGE("Latency stats: capacity must be positive");

        return false;
    }

    for (int i = 0; i < SC_LATENCY_STAGE_COUNT; ++i) {
        stats->samples[i] = malloc(capacity * sizeof(sc_tick));
        if (!stats->samples[i]) {
            LOG_OOM();
            for (int j = 0; j < i; ++j) {
                free(stats->samples[j]);
            }

            return false;
        }
    }

    stats->capacity = capacity;
    sc_latency_stats_reset(stats);

    return true;
}

void
sc_latency_stats_destroy(struct sc_latency_stats *stats) {
    for (int i = 0; i < SC_LATENCY_STAGE_COUNT; ++i) {
        free(stats->samples[i]);
    }
}

void
sc_latency_stats_reset(struct sc_latency_stats *stats) {
    stats->stored = 0;
    stats->shown = 0;
    stats->skipped = 0;
    stats->dropped = 0;
}

void
sc_latency_stats_add(struct sc_latency_stats *stats, sc_tick decode,
                     sc_tick present) {
    ++stats->shown;

    if (stats->stored == stats->capacity) {
        ++stats->dropped;

        return;
    }

    size_t i = stats->stored++;
    stats->samples[SC_LATENCY_STAGE_DECODE][i] = decode;
    stats->samples[SC_LATENCY_STAGE_PRESENT][i] = present;
    stats->samples[SC_LATENCY_STAGE_TOTAL][i] = decode + present;
}

void
sc_latency_stats_add_skipped(struct sc_latency_stats *stats, unsigned count) {
    stats->skipped += count;
}

static int
compare_ticks(const void *a, const void *b) {
    sc_tick x = *(const sc_tick *) a;
    sc_tick y = *(const sc_tick *) b;

    return (x > y) - (x < y);
}

static sc_tick
percentile(const sc_tick *sorted, size_t n, unsigned pct) {
    size_t rank = (n * pct + 99) / 100;

    return sorted[rank - 1];
}

int
sc_latency_stats_format(struct sc_latency_stats *stats, const char *prefix,
                        char *buf, size_t size) {
    if (!stats->shown) {
        buf[0] = '\0';

        return 0;
    }

    double p50[SC_LATENCY_STAGE_COUNT];
    double p95[SC_LATENCY_STAGE_COUNT];
    double max[SC_LATENCY_STAGE_COUNT];
    for (int i = 0; i < SC_LATENCY_STAGE_COUNT; ++i) {
        sc_tick *v = stats->samples[i];
        size_t n = stats->stored;
        qsort(v, n, sizeof(*v), compare_ticks);
        p50[i] = percentile(v, n, 50) / 1000.0;
        p95[i] = percentile(v, n, 95) / 1000.0;
        max[i] = v[n - 1] / 1000.0;
    }

    int len = snprintf(buf, size, "%s: shown=%u skipped=%u "
                       "decode p50=%.2f p95=%.2f max=%.2f ms, "
                       "present p50=%.2f p95=%.2f max=%.2f ms, "
                       "total p50=%.2f p95=%.2f max=%.2f ms",
                       prefix, stats->shown, stats->skipped,
                       p50[0], p95[0], max[0],
                       p50[1], p95[1], max[1],
                       p50[2], p95[2], max[2]);
    if (len < 0 || (size_t) len >= size || !stats->dropped) {
        return len;
    }

    int extra = snprintf(buf + len, size - len,
                         ", sample overflow: %u frames dropped from "
                         "percentiles (capacity %u)",
                         stats->dropped, (unsigned) stats->capacity);

    return extra < 0 ? extra : len + extra;
}
