#ifndef CEEPCEE_RUNTIME_HW_MOCK_BACKEND_DEBUG_H
#define CEEPCEE_RUNTIME_HW_MOCK_BACKEND_DEBUG_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

void ceepcee_mock_backend_reset(void);

void ceepcee_mock_backend_set_input(
    uint8_t player,
    uint8_t up,
    uint8_t down,
    uint8_t left,
    uint8_t right,
    uint8_t button1,
    uint8_t button2,
    uint8_t start);

void ceepcee_mock_backend_set_input_raw(uint8_t player, uint8_t raw_mask);
void ceepcee_mock_backend_set_input_active_low(uint8_t player, uint8_t active_low_mask);
uint8_t ceepcee_mock_backend_input_raw(uint8_t player);

uint8_t ceepcee_mock_backend_profile(void);
uint16_t ceepcee_mock_backend_flags(void);
uint8_t ceepcee_mock_backend_bank(void);
void ceepcee_mock_backend_poke(uint16_t screen_addr, uint8_t value);
uint8_t ceepcee_mock_backend_peek(uint16_t screen_addr);

uint16_t ceepcee_mock_backend_sprite_x(uint8_t sprite_id);
uint16_t ceepcee_mock_backend_sprite_y(uint8_t sprite_id);
uint8_t ceepcee_mock_backend_sprite_visible(uint8_t sprite_id);

uint16_t ceepcee_mock_backend_sound_period(uint8_t channel);
uint8_t ceepcee_mock_backend_sound_volume(uint8_t channel);
uint8_t ceepcee_mock_backend_sound_active(uint8_t channel);

uint8_t ceepcee_mock_backend_raster_enabled(void);
uint8_t ceepcee_mock_backend_raster_pen(void);
uint8_t ceepcee_mock_backend_raster_start_line(void);
uint8_t ceepcee_mock_backend_raster_count(void);
const uint16_t* ceepcee_mock_backend_raster_colors(void);
uint8_t ceepcee_mock_backend_raster_apply_count(void);
uint16_t ceepcee_mock_backend_scroll_display_base(void);
uint8_t ceepcee_mock_backend_scroll_x(void);
uint8_t ceepcee_mock_backend_scroll_y(void);
uint8_t ceepcee_mock_backend_scroll_enabled(void);

#ifdef __cplusplus
}
#endif

#endif
