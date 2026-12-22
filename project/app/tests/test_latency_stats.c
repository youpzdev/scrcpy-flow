#include "common.h"

#include <assert.h>
#include <stdio.h>
#include <string.h>

#include "latency_stats.h"

#define MS(x) SC_TICK_FROM_US((x) * 1000)

static void test_empty(void) {
    struct sc_latency_stats stats;
    bool ok = sc_latency_stats_init(&stats, 8);
    assert(ok);

    char buf[512] = "garbage";
    int len = sc_latency_stats_format(&stats, "latency", buf, sizeof(buf));
    assert(len == 0);
    assert(buf[0] == '\0');

    sc_latency_stats_add_skipped(&stats, 3);
    len = sc_latency_stats_format(&stats, "latency", buf, sizeof(buf));
    assert(len == 0);

    sc_latency_stats_destroy(&stats);
}

static void test_zero_capacity(void) {
    struct sc_latency_stats stats;
    bool ok = sc_latency_stats_init(&stats, 0);
    assert(!ok);
}

static void test_single_frame(void) {
    struct sc_latency_stats stats;
    bool ok = sc_latency_stats_init(&stats, 8);
    assert(ok);

    sc_latency_stats_add(&stats, SC_TICK_FROM_US(1500), SC_TICK_FROM_US(2250));

    char buf[512];
    int len = sc_latency_stats_format(&stats, "latency", buf, sizeof(buf));
    assert(len > 0 && (size_t) len < sizeof(buf));
    const char *expected =
        "latency: shown=1 skipped=0 "
        "decode p50=1.50 p95=1.50 max=1.50 ms, "
        "present p50=2.25 p95=2.25 max=2.25 ms, "
        "total p50=3.75 p95=3.75 max=3.75 ms";
    if (strcmp(buf, expected)) {
        fprintf(stderr, "expected: %s\ngot:      %s\n", expected, buf);
        assert(false);
    }

    sc_latency_stats_destroy(&stats);
}

static void test_order_independent(void) {
    sc_tick values[] = {MS(7), MS(1), MS(9), MS(3), MS(5), MS(2), MS(8)};
    size_t n = sizeof(values) / sizeof(values[0]);

    struct sc_latency_stats a;
    struct sc_latency_stats b;
    bool ok = sc_latency_stats_init(&a, 16);
    assert(ok);
    ok = sc_latency_stats_init(&b, 16);
    assert(ok);

    for (size_t i = 0; i < n; ++i) {
        sc_latency_stats_add(&a, values[i], values[i] / 2);
        sc_latency_stats_add(&b, values[n - 1 - i], values[n - 1 - i] / 2);
    }

    char bufa[512];
    char bufb[512];
    sc_latency_stats_format(&a, "x", bufa, sizeof(bufa));
    sc_latency_stats_format(&b, "x", bufb, sizeof(bufb));
    if (strcmp(bufa, bufb)) {
        fprintf(stderr, "a: %s\nb: %s\n", bufa, bufb);
        assert(false);
    }

    // sorted decode: 1 2 3 5 7 8 9 -> p50 = rank 4 = 5, p95 = rank 7 = 9
    assert(strstr(bufa, "decode p50=5.00 p95=9.00 max=9.00 ms"));

    sc_latency_stats_destroy(&a);
    sc_latency_stats_destroy(&b);
}

static void test_p95_known_set(void) {
    struct sc_latency_stats stats;
    bool ok = sc_latency_stats_init(&stats, 128);
    assert(ok);

    // 1..100 ms shuffled by a stride coprime with 100
    for (int i = 0; i < 100; ++i) {
        int v = (i * 37) % 100 + 1;
        sc_latency_stats_add(&stats, MS(v), 0);
    }
    sc_latency_stats_add_skipped(&stats, 4);

    char buf[512];
    sc_latency_stats_format(&stats, "latency", buf, sizeof(buf));
    if (!strstr(buf, "shown=100 skipped=4 "
                     "decode p50=50.00 p95=95.00 max=100.00 ms")) {
        fprintf(stderr, "got: %s\n", buf);
        assert(false);
    }
    assert(strstr(buf, "present p50=0.00 p95=0.00 max=0.00 ms"));
    assert(strstr(buf, "total p50=50.00 p95=95.00 max=100.00 ms"));
    assert(!strstr(buf, "overflow"));

    sc_latency_stats_destroy(&stats);
}

static void test_overflow(void) {
    struct sc_latency_stats stats;
    bool ok = sc_latency_stats_init(&stats, 10);
    assert(ok);

    for (int i = 1; i <= 25; ++i) {
        sc_latency_stats_add(&stats, MS(i), 0);
    }
    assert(stats.shown == 25);
    assert(stats.stored == 10);
    assert(stats.dropped == 15);

    char buf[512];
    sc_latency_stats_format(&stats, "latency", buf, sizeof(buf));
    // only the first 10 frames are sampled: 1..10
    if (!strstr(buf, "shown=25 skipped=0 decode p50=5.00 p95=10.00 max=10.00 ms")
            || !strstr(buf, "sample overflow: 15 frames dropped "
                            "from percentiles (capacity 10)")) {
        fprintf(stderr, "got: %s\n", buf);
        assert(false);
    }

    sc_latency_stats_reset(&stats);
    assert(stats.shown == 0 && stats.stored == 0 && stats.dropped == 0);
    sc_latency_stats_add(&stats, MS(2), 0);
    sc_latency_stats_format(&stats, "latency", buf, sizeof(buf));
    assert(strstr(buf, "shown=1 "));
    assert(!strstr(buf, "overflow"));

    sc_latency_stats_destroy(&stats);
}

static void test_truncation(void) {
    struct sc_latency_stats stats;
    bool ok = sc_latency_stats_init(&stats, 4);
    assert(ok);
    sc_latency_stats_add(&stats, MS(1), MS(1));

    char buf[16];
    int len = sc_latency_stats_format(&stats, "latency", buf, sizeof(buf));
    assert((size_t) len >= sizeof(buf));

    sc_latency_stats_destroy(&stats);
}

int main(int argc, char *argv[]) {
    (void) argc;
    (void) argv;

    test_empty();
    test_zero_capacity();
    test_single_frame();
    test_order_independent();
    test_p95_known_set();
    test_overflow();
    test_truncation();
    return 0;
}
