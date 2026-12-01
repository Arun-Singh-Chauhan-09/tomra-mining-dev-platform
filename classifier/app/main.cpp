// oresort-cli: reads a CSV of sensor readings and prints a JSON summary.
// Exit code 2 if more than 5% of readings are invalid -> a sensor problem,
// which CI and the operators should notice instead of silently sorting badly.
#include <fstream>
#include <iostream>
#include <string>
#include <vector>

#include "oresort/classifier.hpp"

int main(int argc, char** argv) {
    if (argc != 2) {
        std::cerr << "usage: oresort-cli <particles.csv>\n";
        return 1;
    }
    std::ifstream in(argv[1]);
    if (!in) {
        std::cerr << "cannot open " << argv[1] << "\n";
        return 1;
    }

    std::vector<oresort::Particle> particles;
    std::string line;
    while (std::getline(in, line)) {
        if (auto p = oresort::parse_csv_line(line)) {
            particles.push_back(*p);
        }
    }

    const oresort::Thresholds thresholds;  // defaults
    const auto s = oresort::summarize(particles, thresholds);

    std::cout << "{\"total\":" << s.total() << ",\"ore\":" << s.ore << ",\"waste\":" << s.waste
              << ",\"invalid\":" << s.invalid << "}\n";

    return s.invalid_ratio() > 0.05 ? 2 : 0;
}
