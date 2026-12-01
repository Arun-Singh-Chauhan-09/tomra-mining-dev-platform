// Golden-dataset regression test: a fixed set of recorded readings must always
// produce the same ore/waste/invalid counts. If someone changes a threshold by
// accident (see drills/04-bad-release.md), this test fails in the MR pipeline
// before the package ever reaches Artifactory.
#include <fstream>
#include <iostream>
#include <string>
#include <vector>

#include "oresort/classifier.hpp"

#ifndef GOLDEN_CSV
#error "GOLDEN_CSV must be defined by CMake"
#endif

int main() {
    std::ifstream in(GOLDEN_CSV);
    if (!in) {
        std::cerr << "cannot open golden dataset " << GOLDEN_CSV << "\n";
        return 1;
    }
    std::vector<oresort::Particle> particles;
    std::string line;
    while (std::getline(in, line)) {
        if (auto p = oresort::parse_csv_line(line)) {
            particles.push_back(*p);
        }
    }

    const auto s = oresort::summarize(particles, oresort::Thresholds{});

    // Expected values for data/golden_particles.csv. Change them only together
    // with an intended, reviewed change to the thresholds.
    const int expected_ore = 7, expected_waste = 11, expected_invalid = 2;

    if (s.ore != expected_ore || s.waste != expected_waste || s.invalid != expected_invalid) {
        std::cerr << "golden mismatch: got ore=" << s.ore << " waste=" << s.waste << " invalid=" << s.invalid
                  << ", expected ore=" << expected_ore << " waste=" << expected_waste
                  << " invalid=" << expected_invalid << "\n";
        return 1;
    }
    std::cout << "golden dataset matches\n";
    return 0;
}
