#include "orbit.h"

#include "bpm.h"
#include "miniaudio.h"
#include "player.h"

struct orbit_engine {
    ma_engine engine;
    orbit::Player player;
};

extern "C" {

orbit_engine* orbit_create(void) {
    auto* e = new orbit_engine();
    if (ma_engine_init(nullptr, &e->engine) != MA_SUCCESS) {
        delete e;
        return nullptr;
    }
    if (!e->player.start(&e->engine)) {
        ma_engine_uninit(&e->engine);
        delete e;
        return nullptr;
    }
    return e;
}

void orbit_destroy(orbit_engine* e) {
    if (!e) {
        return;
    }
    e->player.stop();
    ma_engine_uninit(&e->engine);
    delete e;
}

int orbit_load(orbit_engine* e, const char* path) {
    if (!e || !path) {
        return ORBIT_ERR_ARG;
    }
    return e->player.load(path) ? ORBIT_OK : ORBIT_ERR_MA;
}

int orbit_play(orbit_engine* e) {
    if (!e) {
        return ORBIT_ERR_ARG;
    }
    return e->player.play() ? ORBIT_OK : ORBIT_ERR_ARG;
}

int orbit_pause(orbit_engine* e) {
    if (!e) {
        return ORBIT_ERR_ARG;
    }
    return e->player.pause() ? ORBIT_OK : ORBIT_ERR_ARG;
}

int orbit_seek(orbit_engine* e, double seconds) {
    if (!e) {
        return ORBIT_ERR_ARG;
    }
    return e->player.seek(seconds) ? ORBIT_OK : ORBIT_ERR_ARG;
}

double orbit_position(orbit_engine* e) {
    return e ? e->player.position() : 0.0;
}

double orbit_duration(orbit_engine* e) {
    return e ? e->player.duration() : 0.0;
}

void orbit_set_volume(orbit_engine* e, float volume) {
    if (!e) {
        return;
    }
    e->player.set_volume(volume);
}

int orbit_queue_add(orbit_engine* e, const char* path) {
    if (!e || !path) {
        return ORBIT_ERR_ARG;
    }
    e->player.enqueue(path);
    return ORBIT_OK;
}

int orbit_queue_clear(orbit_engine* e) {
    if (!e) {
        return ORBIT_ERR_ARG;
    }
    e->player.clear();
    return ORBIT_OK;
}

int orbit_queue_size(orbit_engine* e) {
    return e ? static_cast<int>(e->player.queue_size()) : 0;
}

int orbit_set_crossfade(orbit_engine* e, double seconds) {
    if (!e) {
        return ORBIT_ERR_ARG;
    }
    e->player.set_crossfade(seconds);
    return ORBIT_OK;
}

int orbit_next(orbit_engine* e) {
    if (!e) {
        return ORBIT_ERR_ARG;
    }
    e->player.skip();
    return ORBIT_OK;
}

bool orbit_is_playing(orbit_engine* e) {
    return e && e->player.is_playing();
}

double orbit_analyze_bpm(const char* path) {
    if (!path) {
        return ORBIT_ERR_ARG;
    }
    return orbit::detect_bpm(path);
}

}
