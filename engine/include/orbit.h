#ifndef ORBIT_H
#define ORBIT_H

#ifdef _WIN32
#  ifdef ORBIT_BUILD
#    define ORBIT_API __declspec(dllexport)
#  else
#    define ORBIT_API __declspec(dllimport)
#  endif
#else
#  define ORBIT_API
#endif

#ifndef __cplusplus
#  include <stdbool.h>
#endif

#ifdef __cplusplus
extern "C" {
#endif

typedef struct orbit_engine orbit_engine;

enum orbit_error {
    ORBIT_OK = 0,
    ORBIT_ERR_ARG = -1,
    ORBIT_ERR_MA = -2,
};

ORBIT_API orbit_engine* orbit_create(void);
ORBIT_API void orbit_destroy(orbit_engine* e);

ORBIT_API int    orbit_load(orbit_engine* e, const char* path);
ORBIT_API int    orbit_play(orbit_engine* e);
ORBIT_API int    orbit_pause(orbit_engine* e);
ORBIT_API int    orbit_seek(orbit_engine* e, double seconds);
ORBIT_API double orbit_position(orbit_engine* e);
ORBIT_API double orbit_duration(orbit_engine* e);
ORBIT_API void   orbit_set_volume(orbit_engine* e, float volume);

ORBIT_API int  orbit_queue_add(orbit_engine* e, const char* path);
ORBIT_API int  orbit_queue_clear(orbit_engine* e);
ORBIT_API int  orbit_queue_size(orbit_engine* e);
ORBIT_API int  orbit_set_crossfade(orbit_engine* e, double seconds);
ORBIT_API int  orbit_next(orbit_engine* e);
ORBIT_API bool orbit_is_playing(orbit_engine* e);

ORBIT_API double orbit_analyze_bpm(const char* path);

#ifdef __cplusplus
}
#endif

#endif
