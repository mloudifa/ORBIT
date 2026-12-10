# ORBIT engine API

the audio engine of my music player project ORBIT. its written in C++ and exposed as a plain C api, so anything can call it - flutter through dart:ffi, tests, other tools.

## what it does

- plays songs: load, play, pause, seek, volume, position
- queue: songs play one after another, with an optional crossfade (0 = gapless)
- bpm analysis: guesses the tempo of a file

the decoding and the audio device come from miniaudio, i just build on top of it.

## the api

the whole contract is in `engine/include/orbit.h`. quick look:

```c
orbit_engine* orbit_create(void);
void          orbit_destroy(orbit_engine* e);

int    orbit_load(orbit_engine* e, const char* path);
int    orbit_play(orbit_engine* e);
int    orbit_pause(orbit_engine* e);
int    orbit_seek(orbit_engine* e, double seconds);
double orbit_position(orbit_engine* e);
double orbit_duration(orbit_engine* e);
void   orbit_set_volume(orbit_engine* e, float volume);

int  orbit_queue_add(orbit_engine* e, const char* path);
int  orbit_queue_clear(orbit_engine* e);
int  orbit_queue_size(orbit_engine* e);
int  orbit_set_crossfade(orbit_engine* e, double seconds);
int  orbit_next(orbit_engine* e);
bool orbit_is_playing(orbit_engine* e);

double orbit_analyze_bpm(const char* path);
```

errors: `0` means ok and negative means something went wrong. no exceptions cross the boundary.

## build

```powershell
cmake -S engine -B engine/build -G "Visual Studio 17 2022" -A x64
cmake --build engine/build --config Release
```

you get `orbit_engine.dll` in `engine/build/Release/`.

## tests

```powershell
engine\build\Release\engine_test.exe C:\Windows\Media\Alarm01.wav
engine\build\Release\player_test.exe song1.wav song2.wav
```

`engine_test` loads a file and prints its duration + bpm, `player_test` queues two songs and checks the crossfade actually happened (its silent, dont worry).

## status

windows only for now. android comes later when the app needs it.
