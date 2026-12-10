#include "player.h"

namespace orbit {

namespace {
constexpr int WORKER_INTERVAL_MS = 100;
constexpr double MAX_CROSSFADE = 12.0;
} // namespace

bool Player::start(ma_engine* engine) {
    if (!engine || running_) {
        return false;
    }
    engine_ = engine;
    running_ = true;
    worker_ = std::thread(&Player::worker_loop, this);
    return true;
}

void Player::stop() {
    if (!running_.exchange(false)) {
        return;
    }
    if (worker_.joinable()) {
        worker_.join();
    }
    std::lock_guard<std::mutex> lock(mutex_);
    unload_slot_locked(next_);
    unload_slot_locked(current_);
}

void Player::enqueue(const char* path) {
    if (!path) {
        return;
    }
    std::lock_guard<std::mutex> lock(mutex_);
    queue_.emplace_back(path);
}

void Player::clear() {
    std::lock_guard<std::mutex> lock(mutex_);
    queue_.clear();
    unload_slot_locked(next_);
}

void Player::set_crossfade(double seconds) {
    if (seconds < 0.0) {
        seconds = 0.0;
    }
    if (seconds > MAX_CROSSFADE) {
        seconds = MAX_CROSSFADE;
    }
    std::lock_guard<std::mutex> lock(mutex_);
    crossfade_seconds_ = seconds;
}

void Player::skip() {
    std::lock_guard<std::mutex> lock(mutex_);
    if (!loaded_[next_]) {
        return;
    }
    swap_slots_locked();
    ma_sound_start(&current_sound());
}

std::size_t Player::queue_size() {
    std::lock_guard<std::mutex> lock(mutex_);
    return queue_.size();
}

bool Player::load(const char* path) {
    if (!path) {
        return false;
    }
    std::lock_guard<std::mutex> lock(mutex_);
    queue_.clear();
    unload_slot_locked(next_);
    unload_slot_locked(current_);

    if (ma_sound_init_from_file(engine_, path, 0, nullptr, nullptr, &current_sound()) != MA_SUCCESS) {
        return false;
    }
    loaded_[current_] = true;
    ma_sound_set_volume(&current_sound(), volume_);
    return true;
}

bool Player::play() {
    std::lock_guard<std::mutex> lock(mutex_);
    return loaded_[current_] && ma_sound_start(&current_sound()) == MA_SUCCESS;
}

bool Player::pause() {
    std::lock_guard<std::mutex> lock(mutex_);
    return loaded_[current_] && ma_sound_stop(&current_sound()) == MA_SUCCESS;
}

bool Player::seek(double seconds) {
    if (seconds < 0.0) {
        return false;
    }
    std::lock_guard<std::mutex> lock(mutex_);
    if (!loaded_[current_]) {
        return false;
    }
    const ma_uint32 rate = ma_engine_get_sample_rate(engine_);
    return ma_sound_seek_to_pcm_frame(&current_sound(), static_cast<ma_uint64>(seconds * rate)) == MA_SUCCESS;
}

double Player::position() {
    std::lock_guard<std::mutex> lock(mutex_);
    return position_locked();
}

double Player::duration() {
    std::lock_guard<std::mutex> lock(mutex_);
    return duration_locked();
}

void Player::set_volume(float volume) {
    std::lock_guard<std::mutex> lock(mutex_);
    volume_ = volume;
    if (loaded_[current_]) {
        ma_sound_set_volume(&current_sound(), volume);
    }
    if (loaded_[next_]) {
        ma_sound_set_volume(&next_sound(), volume);
    }
}

bool Player::is_playing() {
    std::lock_guard<std::mutex> lock(mutex_);
    return loaded_[current_] && ma_sound_is_playing(&current_sound());
}

ma_sound& Player::current_sound() {
    return sounds_[current_];
}

ma_sound& Player::next_sound() {
    return sounds_[next_];
}

void Player::unload_slot_locked(int slot) {
    if (loaded_[slot]) {
        ma_sound_stop(&sounds_[slot]);
        ma_sound_uninit(&sounds_[slot]);
        loaded_[slot] = false;
        if (slot == current_) {
            transitioning_ = false;
        }
    }
}

void Player::load_current_from_queue_locked() {
    const std::string path = queue_.front();
    queue_.erase(queue_.begin());
    if (ma_sound_init_from_file(engine_, path.c_str(), 0, nullptr, nullptr, &current_sound()) != MA_SUCCESS) {
        return;
    }
    loaded_[current_] = true;
    ma_sound_set_volume(&current_sound(), volume_);
}

void Player::swap_slots_locked() {
    unload_slot_locked(current_);
    const int old_current = current_;
    current_ = next_;
    next_ = old_current;
    transitioning_ = false;
}

double Player::position_locked() {
    if (!loaded_[current_]) {
        return 0.0;
    }
    float pos = 0.0f;
    ma_sound_get_cursor_in_seconds(&current_sound(), &pos);
    return pos;
}

double Player::duration_locked() {
    if (!loaded_[current_]) {
        return 0.0;
    }
    float len = 0.0f;
    ma_sound_get_length_in_seconds(&current_sound(), &len);
    return len;
}

void Player::worker_loop() {
    while (running_) {
        std::this_thread::sleep_for(std::chrono::milliseconds(WORKER_INTERVAL_MS));
        std::lock_guard<std::mutex> lock(mutex_);

        if (!loaded_[current_] && !queue_.empty()) {
            load_current_from_queue_locked();
            if (loaded_[current_]) {
                ma_sound_start(&current_sound());
            }
        }

        if (!loaded_[next_] && !queue_.empty()) {
            const std::string path = queue_.front();
            queue_.erase(queue_.begin());
            if (ma_sound_init_from_file(engine_, path.c_str(), 0, nullptr, nullptr, &next_sound()) == MA_SUCCESS) {
                loaded_[next_] = true;
                ma_sound_set_volume(&next_sound(), 0.0f);
            }
        }

        if (!loaded_[current_] || !loaded_[next_]) {
            continue;
        }
        if (!transitioning_ && !ma_sound_is_playing(&current_sound())) {
            continue;
        }

        if (crossfade_seconds_ > 0.0) {
            if (!transitioning_) {
                const double pos = position_locked();
                const double len = duration_locked();
                if (len > 0.0 && pos >= len - crossfade_seconds_) {
                    const auto ms = static_cast<ma_uint64>(crossfade_seconds_ * 1000.0);
                    ma_sound_set_fade_in_milliseconds(&current_sound(), volume_, 0.0f, ms);
                    ma_sound_set_fade_in_milliseconds(&next_sound(), 0.0f, volume_, ms);
                    ma_sound_start(&next_sound());
                    transitioning_ = true;
                    transition_start_ = std::chrono::steady_clock::now();
                }
            } else {
                const double elapsed = std::chrono::duration<double>(
                    std::chrono::steady_clock::now() - transition_start_).count();
                if (elapsed >= crossfade_seconds_) {
                    swap_slots_locked();
                }
            }
        } else {
            if (ma_sound_at_end(&current_sound())) {
                swap_slots_locked();
                ma_sound_start(&current_sound());
            }
        }
    }
}

} // namespace orbit
