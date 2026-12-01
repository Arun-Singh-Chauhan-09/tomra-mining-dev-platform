// Unit tests without a test framework, so the build needs no downloads and
// works the same on the Linux and the Windows runner.
#include <cmath>
#include <cstdlib>
#include <iostream>
#include <limits>

#include "oresort/classifier.hpp"

static int failures = 0;

#define CHECK(cond)                                                              \
    do {                                                                         \
        if (!(cond)) {                                                           \
            std::cerr << __FILE__ << ":" << __LINE__ << " FAILED: " #cond "\n"; \
            ++failures;                                                          \
        }                                                                        \
    } while (0)

int main() {
    using namespace oresort;
    const Thresholds t;

    // Dense particle in the size window is ore.
    CHECK(classify({1, 0.80, 50.0}, t) == Decision::Ore);
    // Exactly on the threshold counts as ore.
    CHECK(classify({2, 0.55, 50.0}, t) == Decision::Ore);
    // Light particle is waste.
    CHECK(classify({3, 0.20, 50.0}, t) == Decision::Waste);
    // Dense but too big for the ejectors is waste.
    CHECK(classify({4, 0.90, 200.0}, t) == Decision::Waste);
    // Dense but too small is waste.
    CHECK(classify({5, 0.90, 5.0}, t) == Decision::Waste);
    // Broken sensor readings are invalid, never ore.
    CHECK(classify({6, 1.50, 50.0}, t) == Decision::Invalid);
    CHECK(classify({7, -0.10, 50.0}, t) == Decision::Invalid);
    CHECK(classify({8, std::numeric_limits<double>::quiet_NaN(), 50.0}, t) == Decision::Invalid);
    CHECK(classify({9, 0.80, 0.0}, t) == Decision::Invalid);

    // CSV parsing.
    auto p = parse_csv_line("42,0.61,33.5");
    CHECK(p.has_value());
    CHECK(p && p->id == 42);
    CHECK(p && std::fabs(p->xrt_attenuation - 0.61) < 1e-9);
    CHECK(!parse_csv_line("id,xrt_attenuation,size_mm").has_value());
    CHECK(!parse_csv_line("garbage").has_value());

    // Summary and invalid ratio.
    const auto s = summarize({{1, 0.8, 50}, {2, 0.1, 50}, {3, 2.0, 50}, {4, 0.9, 60}}, t);
    CHECK(s.ore == 2);
    CHECK(s.waste == 1);
    CHECK(s.invalid == 1);
    CHECK(std::fabs(s.invalid_ratio() - 0.25) < 1e-9);

    if (failures == 0) {
        std::cout << "all unit tests passed\n";
    }
    return failures == 0 ? EXIT_SUCCESS : EXIT_FAILURE;
}
