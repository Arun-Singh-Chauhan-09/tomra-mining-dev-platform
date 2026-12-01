"""Conan 2 recipe: packages oresort so other C++ projects can consume it from
Artifactory instead of copying source around.

    conan create . --version 1.0.0
    conan upload "oresort/1.0.0" -r artifactory --confirm
"""

from conan import ConanFile
from conan.tools.cmake import CMake, CMakeToolchain, cmake_layout


class OresortConan(ConanFile):
    name = "oresort"
    license = "MIT"
    description = "Toy ore/waste classifier used to exercise a C++ dev platform"
    settings = "os", "arch", "compiler", "build_type"
    options = {"shared": [True, False]}
    default_options = {"shared": False}
    exports_sources = "CMakeLists.txt", "include/*", "src/*", "app/*", "tests/*", "data/*"

    def layout(self):
        cmake_layout(self)

    def generate(self):
        tc = CMakeToolchain(self)
        tc.generate()

    def build(self):
        cmake = CMake(self)
        cmake.configure()
        cmake.build()
        # Never package something whose tests fail.
        cmake.test()

    def package(self):
        CMake(self).install()

    def package_info(self):
        self.cpp_info.libs = ["oresort"]
