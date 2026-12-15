#include "AudioAnalysisBridge.h"

#include <atomic>
#include <algorithm>
#include <new>
#include <vector>
#include <cstring>
#include <mach/mach_time.h>

static_assert(__atomic_always_lock_free(sizeof(uint64_t), nullptr),
              "Audio sample ring requires lock-free 64-bit atomics");

struct APAudioSampleRing {
    explicit APAudioSampleRing(uint32_t requestedCapacity)
        : samples(std::max<uint32_t>(requestedCapacity, 2)),
          capacity(static_cast<uint64_t>(samples.size())) {
        mach_timebase_info(&timebase);
        if (timebase.denom == 0) timebase.denom = 1;
    }

    std::vector<float> samples;
    const uint64_t capacity;
    alignas(64) std::atomic<uint64_t> writeIndex{0};
    alignas(64) std::atomic<uint64_t> readIndex{0};
    std::atomic<uint64_t> sampleRateBits{0};
    std::atomic<bool> captureEnabled{false};
    mach_timebase_info_data_t timebase{};
    std::atomic<uint64_t> tapCallbackCount{0};
    std::atomic<uint64_t> maxTapDurationNs{0};
    std::atomic<uint64_t> lateTapIntervals{0};
    std::atomic<uint64_t> maxTapIntervalNs{0};
    std::atomic<uint64_t> lastTapTimeNs{0};
    std::atomic<uint64_t> analysisDroppedFrames{0};

    uint64_t toNanoseconds(uint64_t ticks) const {
        return (ticks / timebase.denom) * timebase.numer
            + ((ticks % timebase.denom) * timebase.numer) / timebase.denom;
    }
};

static void updateMaximum(std::atomic<uint64_t> &target, uint64_t value) {
    uint64_t current = target.load(std::memory_order_relaxed);
    while (current < value && !target.compare_exchange_weak(
        current, value, std::memory_order_relaxed, std::memory_order_relaxed)) {}
}

extern "C" APAudioSampleRing *ap_audio_sample_ring_create(uint32_t capacity) {
    try {
        return new APAudioSampleRing(capacity);
    } catch (...) {
        return nullptr;
    }
}

extern "C" void ap_audio_sample_ring_destroy(APAudioSampleRing *ring) {
    delete ring;
}

extern "C" void ap_audio_sample_ring_push(APAudioSampleRing *ring,
                                            const float *left,
                                            const float *right,
                                            uint32_t frameCount,
                                            double sampleRate) {
    if (!ring) return;

    const uint64_t startTicks = mach_absolute_time();
    const uint64_t startNs = ring->toNanoseconds(startTicks);
    ring->tapCallbackCount.fetch_add(1, std::memory_order_relaxed);

    const uint64_t previousNs = ring->lastTapTimeNs.exchange(startNs, std::memory_order_relaxed);
    if (previousNs != 0 && sampleRate > 0.0 && frameCount > 0) {
        const uint64_t intervalNs = startNs - previousNs;
        updateMaximum(ring->maxTapIntervalNs, intervalNs);
        const uint64_t expectedNs = static_cast<uint64_t>(
            (static_cast<double>(frameCount) / sampleRate) * 1.0e9);
        if (expectedNs > 0 && intervalNs > expectedNs * 3 / 2) {
            ring->lateTapIntervals.fetch_add(1, std::memory_order_relaxed);
        }
    }

    if (left && frameCount > 0 && frameCount <= ring->capacity
        && ring->captureEnabled.load(std::memory_order_relaxed)) {
        if (sampleRate > 0.0) {
            uint64_t bits = 0;
            std::memcpy(&bits, &sampleRate, sizeof(bits));
            ring->sampleRateBits.store(bits, std::memory_order_relaxed);
        }

        const uint64_t write = ring->writeIndex.load(std::memory_order_relaxed);
        const uint64_t read = ring->readIndex.load(std::memory_order_acquire);
        if (write - read + frameCount > ring->capacity) {
            ring->analysisDroppedFrames.fetch_add(frameCount, std::memory_order_relaxed);
        } else {
            for (uint32_t index = 0; index < frameCount; ++index) {
                const float value = right
                    ? (left[index] + right[index]) * 0.5f
                    : left[index];
                ring->samples[(write + index) % ring->capacity] = value;
            }
            ring->writeIndex.store(write + frameCount, std::memory_order_release);
        }
    }

    const uint64_t elapsedNs = ring->toNanoseconds(mach_absolute_time() - startTicks);
    updateMaximum(ring->maxTapDurationNs, elapsedNs);
}

extern "C" void ap_audio_sample_ring_get_stats(APAudioSampleRing *ring,
                                                 uint64_t *callbackCount,
                                                 uint64_t *maxCallbackDurationNs,
                                                 uint64_t *lateIntervals,
                                                 uint64_t *maxIntervalNs,
                                                 uint64_t *analysisDroppedFrames) {
    if (!ring) return;
    if (callbackCount) *callbackCount = ring->tapCallbackCount.load(std::memory_order_relaxed);
    if (maxCallbackDurationNs) *maxCallbackDurationNs = ring->maxTapDurationNs.load(std::memory_order_relaxed);
    if (lateIntervals) *lateIntervals = ring->lateTapIntervals.load(std::memory_order_relaxed);
    if (maxIntervalNs) *maxIntervalNs = ring->maxTapIntervalNs.load(std::memory_order_relaxed);
    if (analysisDroppedFrames) *analysisDroppedFrames = ring->analysisDroppedFrames.load(std::memory_order_relaxed);
}

extern "C" uint32_t ap_audio_sample_ring_read_latest(APAudioSampleRing *ring,
                                                       float *destination,
                                                       uint32_t maximumCount) {
    if (!ring || !destination || maximumCount == 0) return 0;

    uint64_t read = ring->readIndex.load(std::memory_order_relaxed);
    const uint64_t write = ring->writeIndex.load(std::memory_order_acquire);
    uint64_t available = write - read;
    if (available == 0) return 0;

    if (available > maximumCount) {
        read = write - maximumCount;
        available = maximumCount;
    }

    const uint32_t count = static_cast<uint32_t>(available);
    for (uint32_t index = 0; index < count; ++index) {
        destination[index] = ring->samples[(read + index) % ring->capacity];
    }

    ring->readIndex.store(read + count, std::memory_order_release);
    return count;
}

extern "C" void ap_audio_sample_ring_discard(APAudioSampleRing *ring) {
    if (!ring) return;
    const uint64_t write = ring->writeIndex.load(std::memory_order_acquire);
    ring->readIndex.store(write, std::memory_order_release);
}

extern "C" void ap_audio_sample_ring_set_enabled(APAudioSampleRing *ring, int enabled) {
    if (!ring) return;
    ring->captureEnabled.store(enabled != 0, std::memory_order_release);
}

extern "C" double ap_audio_sample_ring_sample_rate(const APAudioSampleRing *ring) {
    if (!ring) return 0.0;
    const uint64_t bits = ring->sampleRateBits.load(std::memory_order_acquire);
    double sampleRate = 0.0;
    std::memcpy(&sampleRate, &bits, sizeof(sampleRate));
    return sampleRate;
}
