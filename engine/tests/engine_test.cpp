#include "orbit.h"

#include <cstdio>

int main(int argc, char** argv) {
    orbit_engine* e = orbit_create();
    if (!e) {
        std::printf("orbit_create failed (no audio device?)\n");
        return 1;
    }

    int exit_code = 0;
    if (argc > 1) {
        const char* path = argv[1];

        const int load = orbit_load(e, path);
        std::printf("load=%d duration=%.2fs position=%.2fs\n",
                    load, orbit_duration(e), orbit_position(e));
        if (load != ORBIT_OK) {
            exit_code = 1;
        }

        std::printf("bpm=%.1f\n", orbit_analyze_bpm(path));
    } else {
        std::printf("engine created (no file given)\n");
    }

    orbit_destroy(e);
    return exit_code;
}
