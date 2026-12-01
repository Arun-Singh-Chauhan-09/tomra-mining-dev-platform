#include "oresort/classifier.hpp"

#include <cmath>
#include <sstream>
#include <stdexcept>

namespace oresort {

Decision classify(const Particle& p, const Thresholds& t) {
    const bool bad_attenuation = std::isnan(p.xrt_attenuation) || p.xrt_attenuation < 0.0 || p.xrt_attenuation > 1.0;
    const bool bad_size = std::isnan(p.size_mm) || p.size_mm <= 0.0;
    if (bad_attenuation || bad_size) {
        return Decision::Invalid;
    }

    const bool dense_enough = p.xrt_attenuation >= t.min_attenuation;
    const bool size_ok = p.size_mm >= t.min_size_mm && p.size_mm <= t.max_size_mm;
    return (dense_enough && size_ok) ? Decision::Ore : Decision::Waste;
}

const char* to_string(Decision d) {
    switch (d) {
        case Decision::Ore: return "ore";
        case Decision::Waste: return "waste";
        case Decision::Invalid: return "invalid";
    }
    return "unknown";
}

std::optional<Particle> parse_csv_line(const std::string& line) {
    std::stringstream ss(line);
    std::string id, att, size;
    if (!std::getline(ss, id, ',') || !std::getline(ss, att, ',') || !std::getline(ss, size)) {
        return std::nullopt;
    }
    try {
        Particle p;
        p.id = std::stoi(id);
        p.xrt_attenuation = std::stod(att);
        p.size_mm = std::stod(size);
        return p;
    } catch (const std::exception&) {
        return std::nullopt;  // header row or garbage
    }
}

Summary summarize(const std::vector<Particle>& particles, const Thresholds& t) {
    Summary s;
    for (const auto& p : particles) {
        switch (classify(p, t)) {
            case Decision::Ore: ++s.ore; break;
            case Decision::Waste: ++s.waste; break;
            case Decision::Invalid: ++s.invalid; break;
        }
    }
    return s;
}

}  // namespace oresort
