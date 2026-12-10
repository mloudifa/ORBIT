#pragma once

#include "miniaudio.h"

#include <atomic>
#include <chrono>
#include <mutex>
#include <string>
#include <thread>
#include <vector>

namespace orbit {

class Player {
public:
    bool start(ma_engine* engine);
    void stop();

    void enqueue(const char* path);
    void clear();
    void set_crossfade(double seconds);
    void skip();

    bool load(const char* path);
    bool play();
    bool pause();
    bool seek(double seconds);
    double position();
    double duration();
    void set_volume(float volume);
    bool is_playing();
    std::size_t queue_size();

private:
    void worker_loop();

    ma_sound& current_sound();
    ma_sound& next_sound();

    void unload_slot_locked(int slot);
    void load_current_from_queue_locked();
    void swap_slots_locked();
    double position_locked();
    double duration_locked();

    ma_engine* engine_ = nullptr;

    std::mutex mutex_;
    std::thread worker_;
    std::atomic<bool> running_{false};

    std::vector<std::string> queue_;
    ma_sound sounds_[2]{};
    bool loaded_[2]{};
    int current_ = 0;
    int next_ = 1;
    double crossfade_seconds_ = 0.0;
    bool transitioning_ = false;
    std::chrono::steady_clock::time_point transition_start_{};
    float volume_ = 1.0f;
};

} // namespace orbit
