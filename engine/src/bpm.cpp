#include "bpm.h"

#include "miniaudio.h"

#include <cmath>
#include <cstddef>
#include <vector>

namespace orbit {

namespace {

constexpr ma_uint32 HOP = 1024;
constexpr double BPM_MIN = 60.0;
constexpr double BPM_MAX = 200.0;
constexpr double BPM_STEP = 0.5;
constexpr std::size_t MIN_FRAMES = 100;

constexpr double TEMPO_LOW = 80.0;
constexpr double TEMPO_HIGH = 180.0;

} // namespace

static std::vector<float> decode_envelope(const char* path, ma_uint32* sample_rate_out) {
    std::vector<float> envelope;

    ma_decoder_config config = ma_decoder_config_init(ma_format_f32, 1, 0);
    ma_decoder decoder;
    if (ma_decoder_init_file(path, &config, &decoder) != MA_SUCCESS) {
        return envelope;
    }
    *sample_rate_out = decoder.outputSampleRate;

    float buffer[HOP];
    ma_uint64 read = 0;
    while (ma_decoder_read_pcm_frames(&decoder, buffer, HOP, &read) == MA_SUCCESS && read > 0) {
        double sum = 0.0;
        for (ma_uint64 i = 0; i < read; ++i) {
            sum += static_cast<double>(buffer[i]) * static_cast<double>(buffer[i]);
        }
        envelope.push_back(static_cast<float>(std::sqrt(sum / static_cast<double>(read))));
        if (read < HOP) {
            break;
        }
    }
    ma_decoder_uninit(&decoder);
    return envelope;
}

static std::vector<double> onset_strength(const std::vector<float>& envelope) {
    std::vector<double> onset(envelope.size(), 0.0);
    double total = 0.0;
    for (std::size_t i = 1; i < envelope.size(); ++i) {
        const double diff = static_cast<double>(envelope[i]) - static_cast<double>(envelope[i - 1]);
        if (diff > 0.0) {
            onset[i] = diff;
            total += diff;
        }
    }
    if (total <= 0.0) {
        return {};
    }
    return onset;
}

static std::size_t best_lag(const std::vector<double>& onset, double frames_per_second) {
    std::size_t best = 0;
    double best_score = 0.0;

    for (double bpm = BPM_MIN; bpm <= BPM_MAX; bpm += BPM_STEP) {
        const auto lag = static_cast<std::size_t>(std::llround(frames_per_second * 60.0 / bpm));
        if (lag == 0 || lag >= onset.size()) {
            continue;
        }

        double score = 0.0;
        std::size_t count = 0;
        for (std::size_t i = 0; i + lag < onset.size(); ++i) {
            score += onset[i] * onset[i + lag];
            ++count;
        }
        if (count > 0) {
            score /= static_cast<double>(count);
        }
        if (score > best_score) {
            best_score = score;
            best = lag;
        }
    }
    return best;
}

static double tempo_from_lag(std::size_t lag, double frames_per_second) {
    double bpm = 60.0 * frames_per_second / static_cast<double>(lag);
    while (bpm < TEMPO_LOW) {
        bpm *= 2.0;
    }
    while (bpm > TEMPO_HIGH) {
        bpm /= 2.0;
    }
    return bpm;
}

double detect_bpm(const char* path) {
    ma_uint32 sample_rate = 0;

    const std::vector<float> envelope = decode_envelope(path, &sample_rate);
    if (envelope.size() < MIN_FRAMES) {
        return -1.0;
    }

    const std::vector<double> onset = onset_strength(envelope);
    if (onset.empty()) {
        return -1.0;
    }

    const double frames_per_second = static_cast<double>(sample_rate) / static_cast<double>(HOP);
    const std::size_t lag = best_lag(onset, frames_per_second);
    if (lag == 0) {
        return -1.0;
    }

    return tempo_from_lag(lag, frames_per_second);
}

} // namespace orbit
