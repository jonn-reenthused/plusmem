#include <stdint.h>

#include "../include/cpc_runtime.h"

typedef struct mock_input_state {
  uint8_t up;
  uint8_t down;
  uint8_t left;
  uint8_t right;
  uint8_t button1;
  uint8_t button2;
  uint8_t start;
} mock_input_state_t;

typedef struct mock_sprite_state {
  uint16_t x;
  uint16_t y;
  uint8_t visible;
} mock_sprite_state_t;

typedef struct mock_sound_state {
  uint16_t period;
  uint8_t volume;
  uint8_t active;
} mock_sound_state_t;

static mock_input_state_t g_input[2];
static mock_sprite_state_t g_sprite[16];
static mock_sound_state_t g_sound[3];
static uint8_t g_profile;
static uint16_t g_flags;
static uint8_t g_bank;
static uint8_t g_raster_enabled;
static uint8_t g_raster_pen;
static uint8_t g_raster_start_line;
static uint8_t g_raster_count;
static const uint16_t* g_raster_colors;
static uint8_t g_raster_apply_count;
static uint16_t g_scroll_display_base;
static uint8_t g_scroll_x;
static uint8_t g_scroll_y;
static uint8_t g_scroll_enabled;
static uint8_t g_screen_pen[16];
static uint8_t g_screen_ram[0x4000];

static uint8_t* ceepcee_mock_backend_screen_ptr(uint16_t screen_addr) {
  if (screen_addr < 0xC000 || screen_addr > 0xFFFF) {
    return 0;
  }

  return &g_screen_ram[(uint16_t)(screen_addr - 0xC000)];
}

#ifdef CEEPCEE_MOCK_BACKEND_DISABLE_INPUT
void ceepcee_input_backend_reset(void);
#endif

void ceepcee_mock_backend_reset(void) {
#ifndef CEEPCEE_MOCK_BACKEND_DISABLE_INPUT
  for (uint8_t i = 0; i < 2; ++i) {
    g_input[i] = (mock_input_state_t){0, 0, 0, 0, 0, 0, 0};
  }
#else
  ceepcee_input_backend_reset();
#endif
  for (uint8_t i = 0; i < 16; ++i) {
    g_sprite[i] = (mock_sprite_state_t){0, 0, 0};
  }
  for (uint8_t i = 0; i < 3; ++i) {
    g_sound[i] = (mock_sound_state_t){0, 0, 0};
  }
  g_profile = 0;
  g_flags = 0;
  g_bank = 0;
  g_raster_enabled = 0;
  g_raster_pen = 0;
  g_raster_start_line = 0;
  g_raster_count = 0;
  g_raster_colors = 0;
  g_raster_apply_count = 0;
  g_scroll_display_base = 0;
  g_scroll_x = 0;
  g_scroll_y = 0;
  g_scroll_enabled = 0;
  for (uint8_t i = 0; i < 16; ++i) {
    g_screen_pen[i] = 0;
  }
  for (uint16_t i = 0; i < sizeof(g_screen_ram); ++i) {
    g_screen_ram[i] = 0;
  }
}

#ifndef CEEPCEE_MOCK_BACKEND_DISABLE_INPUT
void ceepcee_mock_backend_set_input_raw(uint8_t player, uint8_t raw_mask) {
  if (player >= 2) {
    return;
  }

  g_input[player].up = (raw_mask & CPC_INPUT_UP_MASK) ? 1 : 0;
  g_input[player].down = (raw_mask & CPC_INPUT_DOWN_MASK) ? 1 : 0;
  g_input[player].left = (raw_mask & CPC_INPUT_LEFT_MASK) ? 1 : 0;
  g_input[player].right = (raw_mask & CPC_INPUT_RIGHT_MASK) ? 1 : 0;
  g_input[player].button1 = (raw_mask & CPC_INPUT_BUTTON1_MASK) ? 1 : 0;
  g_input[player].button2 = (raw_mask & CPC_INPUT_BUTTON2_MASK) ? 1 : 0;
  g_input[player].start = (raw_mask & CPC_INPUT_START_MASK) ? 1 : 0;
}

uint8_t ceepcee_mock_backend_input_raw(uint8_t player) {
  uint8_t raw_mask = 0;

  if (player >= 2) {
    return 0;
  }

  raw_mask |= g_input[player].up ? CPC_INPUT_UP_MASK : 0;
  raw_mask |= g_input[player].down ? CPC_INPUT_DOWN_MASK : 0;
  raw_mask |= g_input[player].left ? CPC_INPUT_LEFT_MASK : 0;
  raw_mask |= g_input[player].right ? CPC_INPUT_RIGHT_MASK : 0;
  raw_mask |= g_input[player].button1 ? CPC_INPUT_BUTTON1_MASK : 0;
  raw_mask |= g_input[player].button2 ? CPC_INPUT_BUTTON2_MASK : 0;
  raw_mask |= g_input[player].start ? CPC_INPUT_START_MASK : 0;

  return raw_mask;
}

void ceepcee_mock_backend_set_input(
    uint8_t player,
    uint8_t up,
    uint8_t down,
    uint8_t left,
    uint8_t right,
    uint8_t button1,
    uint8_t button2,
    uint8_t start) {
  if (player >= 2) {
    return;
  }

  ceepcee_mock_backend_set_input_raw(
      player,
      (up ? CPC_INPUT_UP_MASK : 0) |
      (down ? CPC_INPUT_DOWN_MASK : 0) |
      (left ? CPC_INPUT_LEFT_MASK : 0) |
      (right ? CPC_INPUT_RIGHT_MASK : 0) |
      (button1 ? CPC_INPUT_BUTTON1_MASK : 0) |
      (button2 ? CPC_INPUT_BUTTON2_MASK : 0) |
      (start ? CPC_INPUT_START_MASK : 0));
}
#endif

int ceepcee_hw_init(uint8_t profile, uint16_t flags) {
  g_profile = profile;
  g_flags = flags;
  return 0;
}

void ceepcee_hw_vblank_wait(void) {
  if (g_raster_enabled) {
    ++g_raster_apply_count;
  }
}

#ifndef CEEPCEE_MOCK_BACKEND_DISABLE_INPUT
void ceepcee_hw_input_poll(void) {}

uint8_t ceepcee_hw_input_up(uint8_t player) {
  if (player >= 2) {
    return 0;
  }
  return g_input[player].up;
}

uint8_t ceepcee_hw_input_down(uint8_t player) {
  if (player >= 2) {
    return 0;
  }
  return g_input[player].down;
}

uint8_t ceepcee_hw_input_left(uint8_t player) {
  if (player >= 2) {
    return 0;
  }
  return g_input[player].left;
}

uint8_t ceepcee_hw_input_right(uint8_t player) {
  if (player >= 2) {
    return 0;
  }
  return g_input[player].right;
}

uint8_t ceepcee_hw_input_button1(uint8_t player) {
  if (player >= 2) {
    return 0;
  }
  return g_input[player].button1;
}

uint8_t ceepcee_hw_input_button2(uint8_t player) {
  if (player >= 2) {
    return 0;
  }
  return g_input[player].button2;
}

uint8_t ceepcee_hw_input_start(uint8_t player) {
  if (player >= 2) {
    return 0;
  }
  return g_input[player].start;
}
#endif

void ceepcee_hw_sprite_show(uint8_t sprite_id, uint8_t visible) {
  if (sprite_id < 16) {
    g_sprite[sprite_id].visible = visible ? 1 : 0;
  }
}

void ceepcee_hw_sprite_move(uint8_t sprite_id, uint16_t x, uint16_t y) {
  if (sprite_id < 16) {
    g_sprite[sprite_id].x = x;
    g_sprite[sprite_id].y = y;
  }
}

void ceepcee_hw_sprite_pixels_set_id(uint8_t sprite_id, const uint8_t* pixels) {
  (void)sprite_id;
  (void)pixels;
}

uint8_t ceepcee_hw_sprite_collides(uint8_t sprite_a, uint8_t sprite_b, uint16_t tolerance) {
  uint16_t dx;
  uint16_t dy;
  uint16_t threshold;

  if (sprite_a >= 16 || sprite_b >= 16) {
    return 0;
  }

  if (!g_sprite[sprite_a].visible || !g_sprite[sprite_b].visible) {
    return 0;
  }

  dx = (g_sprite[sprite_a].x >= g_sprite[sprite_b].x)
      ? (uint16_t)(g_sprite[sprite_a].x - g_sprite[sprite_b].x)
      : (uint16_t)(g_sprite[sprite_b].x - g_sprite[sprite_a].x);
  dy = (g_sprite[sprite_a].y >= g_sprite[sprite_b].y)
      ? (uint16_t)(g_sprite[sprite_a].y - g_sprite[sprite_b].y)
      : (uint16_t)(g_sprite[sprite_b].y - g_sprite[sprite_a].y);
  threshold = (uint16_t)(16u + tolerance);

  return (uint8_t)((dx < threshold) && (dy < threshold));
}

void ceepcee_hw_sound_tone(uint8_t channel, uint16_t period, uint8_t volume) {
  if (channel < 3) {
    g_sound[channel].period = period;
    g_sound[channel].volume = volume;
    g_sound[channel].active = 1;
  }
}

void ceepcee_hw_sound_silence(uint8_t channel) {
  if (channel < 3) {
    g_sound[channel].active = 0;
    g_sound[channel].volume = 0;
  }
}

void ceepcee_hw_bank_select(uint8_t bank_id) {
  g_bank = bank_id;
}

void ceepcee_hw_bank_disable(void) {
  g_bank = 0;
}

void ceepcee_hw_scroll_set_display_base(uint16_t crtc_offset_chars) {
  g_scroll_display_base = crtc_offset_chars;
}

void ceepcee_hw_scroll_set_fine(uint8_t x_offset, uint8_t y_offset) {
  g_scroll_x = (uint8_t)(x_offset & 0x0F);
  g_scroll_y = (uint8_t)(y_offset & 0x0F);
  g_scroll_enabled = 1;
}

void ceepcee_hw_scroll_disable(void) {
  g_scroll_enabled = 0;
}

void cpc_sw_sprite_draw_opaque_mode0(const uint8_t* pixels, uint8_t width_bytes, uint8_t height_lines, uint16_t screen_addr, uint8_t source_stride) {
  uint8_t* dst = ceepcee_mock_backend_screen_ptr(screen_addr);

  if (!pixels || !dst) {
    return;
  }

  for (uint8_t row = 0; row < height_lines; ++row) {
    uint16_t src_base = (uint16_t)row * (uint16_t)source_stride;
    uint16_t dst_base = (uint16_t)(dst - g_screen_ram) + ((uint16_t)row * 80u);

    if ((uint16_t)(dst_base + width_bytes) > sizeof(g_screen_ram)) {
      return;
    }

    for (uint8_t col = 0; col < width_bytes; ++col) {
      g_screen_ram[dst_base + col] = pixels[src_base + col];
    }
  }
}

void cpc_sw_sprite_draw_masked_mode0(const uint8_t* pixels, const uint8_t* masks, uint8_t width_bytes, uint8_t height_lines, uint16_t screen_addr, uint8_t source_stride) {
  uint8_t* dst = ceepcee_mock_backend_screen_ptr(screen_addr);

  if (!pixels || !masks || !dst) {
    return;
  }

  for (uint8_t row = 0; row < height_lines; ++row) {
    uint16_t src_base = (uint16_t)row * (uint16_t)source_stride;
    uint16_t dst_base = (uint16_t)(dst - g_screen_ram) + ((uint16_t)row * 80u);

    if ((uint16_t)(dst_base + width_bytes) > sizeof(g_screen_ram)) {
      return;
    }

    for (uint8_t col = 0; col < width_bytes; ++col) {
      g_screen_ram[dst_base + col] = (uint8_t)((g_screen_ram[dst_base + col] & masks[src_base + col]) | pixels[src_base + col]);
    }
  }
}

void ceepcee_hw_pen_set(uint8_t pen, uint8_t ink) {
  if (pen < 16) {
    g_screen_pen[pen] = ink;
  }
}

void cpc_screen_clear_mode0(uint8_t fill_byte) {
  for (uint16_t i = 0; i < sizeof(g_screen_ram); ++i) {
    g_screen_ram[i] = fill_byte;
  }
}

void ceepcee_hw_raster_set_program(uint8_t pen, uint8_t start_line, const uint16_t* colors, uint8_t count) {
  if (!colors || count == 0) {
    g_raster_enabled = 0;
    g_raster_count = 0;
    g_raster_colors = 0;
    return;
  }

  g_raster_enabled = 1;
  g_raster_pen = (uint8_t)(pen & 0x0F);
  g_raster_start_line = start_line;
  g_raster_count = count;
  g_raster_colors = colors;
}

void ceepcee_hw_raster_disable(void) {
  g_raster_enabled = 0;
  g_raster_count = 0;
  g_raster_colors = 0;
}

uint8_t ceepcee_mock_backend_profile(void) {
  return g_profile;
}

uint16_t ceepcee_mock_backend_flags(void) {
  return g_flags;
}

uint8_t ceepcee_mock_backend_bank(void) {
  return g_bank;
}

void ceepcee_mock_backend_poke(uint16_t screen_addr, uint8_t value) {
  uint8_t* dst = ceepcee_mock_backend_screen_ptr(screen_addr);

  if (dst) {
    *dst = value;
  }
}

uint8_t ceepcee_mock_backend_peek(uint16_t screen_addr) {
  uint8_t* dst = ceepcee_mock_backend_screen_ptr(screen_addr);

  if (!dst) {
    return 0;
  }

  return *dst;
}

uint16_t ceepcee_mock_backend_sprite_x(uint8_t sprite_id) {
  if (sprite_id >= 16) {
    return 0;
  }
  return g_sprite[sprite_id].x;
}

uint16_t ceepcee_mock_backend_sprite_y(uint8_t sprite_id) {
  if (sprite_id >= 16) {
    return 0;
  }
  return g_sprite[sprite_id].y;
}

uint8_t ceepcee_mock_backend_sprite_visible(uint8_t sprite_id) {
  if (sprite_id >= 16) {
    return 0;
  }
  return g_sprite[sprite_id].visible;
}

uint16_t ceepcee_mock_backend_sound_period(uint8_t channel) {
  if (channel >= 3) {
    return 0;
  }
  return g_sound[channel].period;
}

uint8_t ceepcee_mock_backend_sound_volume(uint8_t channel) {
  if (channel >= 3) {
    return 0;
  }
  return g_sound[channel].volume;
}

uint8_t ceepcee_mock_backend_sound_active(uint8_t channel) {
  if (channel >= 3) {
    return 0;
  }
  return g_sound[channel].active;
}

uint8_t ceepcee_mock_backend_raster_enabled(void) {
  return g_raster_enabled;
}

uint8_t ceepcee_mock_backend_raster_pen(void) {
  return g_raster_pen;
}

uint8_t ceepcee_mock_backend_raster_start_line(void) {
  return g_raster_start_line;
}

uint8_t ceepcee_mock_backend_raster_count(void) {
  return g_raster_count;
}

const uint16_t* ceepcee_mock_backend_raster_colors(void) {
  return g_raster_colors;
}

uint8_t ceepcee_mock_backend_raster_apply_count(void) {
  return g_raster_apply_count;
}

uint16_t ceepcee_mock_backend_scroll_display_base(void) {
  return g_scroll_display_base;
}

uint8_t ceepcee_mock_backend_scroll_x(void) {
  return g_scroll_x;
}

uint8_t ceepcee_mock_backend_scroll_y(void) {
  return g_scroll_y;
}

uint8_t ceepcee_mock_backend_scroll_enabled(void) {
  return g_scroll_enabled;
}
