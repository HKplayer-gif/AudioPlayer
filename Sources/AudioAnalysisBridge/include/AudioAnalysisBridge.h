#ifndef AUDIO_ANALYSIS_BRIDGE_H
#define AUDIO_ANALYSIS_BRIDGE_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct APAudioSampleRing APAudioSampleRing;

APAudioSampleRing *ap_audio_sample_ring_create(uint32_t capacity);
void ap_audio_sample_ring_destroy(APAudioSampleRing *ring);
void ap_audio_sample_ring_push(APAudioSampleRing *ring,
                               const float *left,
                               const float *right,
                               uint32_t frame_count,
                               double sample_rate);
void ap_audio_sample_ring_get_stats(APAudioSampleRing *ring,
                                    uint64_t *callback_count,
                                    uint64_t *max_callback_duration_ns,
                                    uint64_t *late_intervals,
                                    uint64_t *max_interval_ns,
                                    uint64_t *analysis_dropped_frames);
uint32_t ap_audio_sample_ring_read_latest(APAudioSampleRing *ring,
                                          float *destination,
                                          uint32_t maximum_count);
void ap_audio_sample_ring_discard(APAudioSampleRing *ring);
void ap_audio_sample_ring_set_enabled(APAudioSampleRing *ring, int enabled);
double ap_audio_sample_ring_sample_rate(const APAudioSampleRing *ring);

#ifdef __cplusplus
}
#endif
#endif
