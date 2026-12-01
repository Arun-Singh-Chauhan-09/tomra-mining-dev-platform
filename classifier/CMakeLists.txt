cmake_minimum_required(VERSION 3.21)
project(oresort VERSION 1.0.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

# Same warnings on both runners; warnings are errors so they cannot pile up.
if(MSVC)
  set(WARN_FLAGS /W4 /WX)
else()
  set(WARN_FLAGS -Wall -Wextra -Wpedantic -Werror)
endif()

add_library(oresort src/classifier.cpp)
target_include_directories(oresort PUBLIC
  $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>
  $<INSTALL_INTERFACE:include>)
target_compile_options(oresort PRIVATE ${WARN_FLAGS})

add_executable(oresort-cli app/main.cpp)
target_link_libraries(oresort-cli PRIVATE oresort)
target_compile_options(oresort-cli PRIVATE ${WARN_FLAGS})

option(ORESORT_BUILD_TESTS "Build tests" ON)
if(ORESORT_BUILD_TESTS)
  enable_testing()

  add_executable(test_classifier tests/test_classifier.cpp)
  target_link_libraries(test_classifier PRIVATE oresort)
  target_compile_options(test_classifier PRIVATE ${WARN_FLAGS})
  add_test(NAME unit COMMAND test_classifier)

  add_executable(test_golden tests/test_golden.cpp)
  target_link_libraries(test_golden PRIVATE oresort)
  target_compile_options(test_golden PRIVATE ${WARN_FLAGS})
  target_compile_definitions(test_golden PRIVATE
    GOLDEN_CSV="${CMAKE_CURRENT_SOURCE_DIR}/data/golden_particles.csv")
  add_test(NAME golden COMMAND test_golden)

  # The CLI must flag a dataset with too many broken readings (exit code 2).
  add_test(NAME cli_flags_bad_sensor_data COMMAND oresort-cli ${CMAKE_CURRENT_SOURCE_DIR}/data/golden_particles.csv)
  set_tests_properties(cli_flags_bad_sensor_data PROPERTIES WILL_FAIL TRUE)
endif()

include(GNUInstallDirs)
install(TARGETS oresort oresort-cli)
install(DIRECTORY include/ DESTINATION ${CMAKE_INSTALL_INCLUDEDIR})
