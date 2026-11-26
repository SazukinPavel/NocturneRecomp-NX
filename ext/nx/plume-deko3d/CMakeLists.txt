# Plume on deko3d only, for the Switch build (see ../README.md). The desktop
# builds use ext/plume. Adapted from pacman-nx's plume CMakeLists.txt, without
# its Vulkan (NVK) back end: deko3d is the only renderer here.
cmake_minimum_required(VERSION 3.20)
project(plume CXX)

set(PLUME_SWITCH_UAM_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../uam" CACHE PATH "uam source")
if(NOT DEFINED DEVKITPRO)
    set(DEVKITPRO "$ENV{DEVKITPRO}")
endif()

add_library(plume STATIC
    plume_deko3d.cpp
    plume_deko3d_commands.cpp)
target_include_directories(plume PUBLIC "${CMAKE_CURRENT_SOURCE_DIR}")
target_compile_features(plume PUBLIC cxx_std_20)
target_compile_definitions(plume PUBLIC PLUME_DEKO3D=1)

# uam, built for the Switch as the static uamlib (its CMake does that when
# NX_ROOT is set).
if(NOT TARGET uamlib)
    set(NX_ROOT "${DEVKITPRO}/libnx")
    add_subdirectory("${PLUME_SWITCH_UAM_DIR}" "${CMAKE_CURRENT_BINARY_DIR}/uam")
endif()
target_include_directories(plume PRIVATE "${PLUME_SWITCH_UAM_DIR}")

# uam's Mesa and any other Mesa in the link define C functions of the same
# names with other signatures (ralloc, hash tables). uam goes in as one object
# whose strong symbols are local except its uam:: API (plume_uam_localize.cmake).
set(plume_bin "${DEVKITPRO}/devkitA64/bin")
set(plume_uam_local "${CMAKE_CURRENT_BINARY_DIR}/uam_local.o")
add_custom_command(
    OUTPUT "${plume_uam_local}"
    COMMAND "${CMAKE_COMMAND}" "-DLD=${plume_bin}/aarch64-none-elf-ld"
            "-DNM=${plume_bin}/aarch64-none-elf-nm"
            "-DOBJCOPY=${plume_bin}/aarch64-none-elf-objcopy"
            "-DARCHIVE=$<TARGET_FILE:uamlib>" "-DOUT=${plume_uam_local}"
            -P "${CMAKE_CURRENT_SOURCE_DIR}/plume_uam_localize.cmake"
    DEPENDS uamlib "${CMAKE_CURRENT_SOURCE_DIR}/plume_uam_localize.cmake"
    COMMENT "uam with its strong symbols local but its API (uam_local.o)"
    VERBATIM)
add_custom_target(plume_uam_local DEPENDS "${plume_uam_local}")
add_dependencies(plume plume_uam_local)

# PLUME_DEKO3D_DEBUG: devkitPro's checking deko3d (libdeko3dd.a) and guard
# bytes after every memory block. Slower; for tests.
option(PLUME_DEKO3D_DEBUG "Link the debug deko3d library (input checks)" OFF)
if(PLUME_DEKO3D_DEBUG)
    set(plume_deko3d_lib "${DEVKITPRO}/libnx/lib/libdeko3dd.a")
    target_compile_definitions(plume PRIVATE PLUME_DEKO3D_GUARDS=1)
else()
    set(plume_deko3d_lib "${DEVKITPRO}/libnx/lib/libdeko3d.a")
endif()
target_link_libraries(plume PUBLIC "${plume_uam_local}" "${plume_deko3d_lib}" nx)
