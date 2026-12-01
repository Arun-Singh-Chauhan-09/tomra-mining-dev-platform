// oresort: a tiny ore/waste classifier used as the "product" this dev platform
// builds, tests, packages and ships. It is deliberately small so the repo
// focuses on the platform around it, not on the algorithm.
#pragma once

#include <optional>
#include <string>
#include <vector>

namespace oresort {

// One particle as seen by the sensor on the conveyor belt.
struct Particle {
    int id = 0;
    double xrt_attenuation = 0.0;  // 0..1, how much X-ray is absorbed (dense = ore-like)
    double size_mm = 0.0;          // estimated particle size from the image
};

enum class Decision { Ore, Waste, Invalid };

// Tuning values. In a real sorter these come from a per-site recipe.
struct Thresholds {
    double min_attenuation = 0.55;
    double min_size_mm = 10.0;
    double max_size_mm = 120.0;
};

// Invalid  = the reading itself is broken (sensor fault, NaN, negative size).
// Ore      = dense enough and inside the size window the ejectors can handle.
// Waste    = everything else.
Decision classify(const Particle& p, const Thresholds& t);

const char* to_string(Decision d);

// Parses "id,xrt_attenuation,size_mm". Returns nullopt for headers/bad lines.
std::optional<Particle> parse_csv_line(const std::string& line);

struct Summary {
    int ore = 0;
    int waste = 0;
    int invalid = 0;
    int total() const { return ore + waste + invalid; }
    double invalid_ratio() const { return total() == 0 ? 0.0 : static_cast<double>(invalid) / total(); }
};

Summary summarize(const std::vector<Particle>& particles, const Thresholds& t);

}  // namespace oresort
