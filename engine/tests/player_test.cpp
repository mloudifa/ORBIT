#include "orbit.h"

#include <chrono>
#include <cstdio>
#include <thread>

int main(int argc, char** argv) {
    setvbuf(stdout, nullptr, _IONBF, 0);
    if (argc < 3) {
        std::printf("usage: player_test song1 song2\n");
        return 1;
    }

    orbit_engine* e = orbit_create();
    if (!e) {
        std::printf("orbit_create failed\n");
        return 1;
    }

    orbit_set_volume(e, 0.0f);
    orbit_set_crossfade(e, 0.5);

    orbit_queue_add(e, argv[1]);
    orbit_queue_add(e, argv[2]);

    bool transitioned = false;
    double last = 0.0;
    for (int i = 0; i < 10; ++i) {
        std::this_thread::sleep_for(std::chrono::milliseconds(500));
        const double pos = orbit_position(e);
        std::printf("t=%.1fs pos=%.2f playing=%d queue=%d\n",
                    (i + 1) * 0.5, pos, int(orbit_is_playing(e)), orbit_queue_size(e));
        if (pos + 0.3 < last) {
            transitioned = true;
        }
        last = pos;
    }

    orbit_destroy(e);
    std::printf(transitioned ? "PASS: crossfaded to the next song\n"
                             : "FAIL: no transition observed\n");
    return transitioned ? 0 : 1;
}
