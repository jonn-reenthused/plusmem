#include "../include/cpc_runtime.h"

#ifdef CEEPCEE_RUNTIME_USE_HW_BACKEND

int ceepcee_hw_init(uint8_t profile, uint16_t flags);
void ceepcee_hw_vblank_wait(void);
void ceepcee_hw_input_poll(void);
#ifdef CEEPCEE_RUNTIME_USE_HW_INPUT_RAW_API
uint8_t ceepcee_hw_input_raw(uint8_t player);
#else
uint8_t ceepcee_hw_input_up(uint8_t player);
uint8_t ceepcee_hw_input_down(uint8_t player);
uint8_t ceepcee_hw_input_left(uint8_t player);
uint8_t ceepcee_hw_input_right(uint8_t player);
uint8_t ceepcee_hw_input_button1(uint8_t player);
uint8_t ceepcee_hw_input_button2(uint8_t player);
uint8_t ceepcee_hw_input_start(uint8_t player);
#endif
void ceepcee_hw_sprite_show(uint8_t sprite_id, uint8_t visible);
void ceepcee_hw_sprite_move(uint8_t sprite_id, uint16_t x, uint16_t y);
void ceepcee_hw_sprite_pixels_set_id(uint8_t sprite_id, const uint8_t* pixels);
uint8_t ceepcee_hw_sprite_collides(uint8_t sprite_a, uint8_t sprite_b, uint16_t tolerance);
void ceepcee_hw_sound_tone(uint8_t channel, uint16_t period, uint8_t volume);
void ceepcee_hw_sound_silence(uint8_t channel);
void ceepcee_hw_bank_select(uint8_t bank_id);
void ceepcee_hw_bank_disable(void);
void ceepcee_hw_pen_set(uint8_t pen, uint8_t ink);
void ceepcee_hw_scroll_set_display_base(uint16_t crtc_offset_chars);
void ceepcee_hw_scroll_set_fine(uint8_t x_offset, uint8_t y_offset);
void ceepcee_hw_scroll_disable(void);
void ceepcee_hw_raster_set_program(uint8_t pen, uint8_t start_line, const uint16_t* colors, uint8_t count);
void ceepcee_hw_raster_disable(void);

#else

typedef struct host_sprite_state {
  uint16_t x;
  uint16_t y;
  uint8_t visible;
} host_sprite_state_t;

typedef struct host_sound_state {
  uint16_t period;
  uint8_t volume;
  uint8_t active;
} host_sound_state_t;

static cpc_input_state_t g_host_input[2];
static host_sprite_state_t g_host_sprite[16];
static host_sound_state_t g_host_sound[3];
static uint8_t g_host_bank;
static uint8_t g_host_font_id;
static uint8_t g_host_raster_pen;
static uint8_t g_host_raster_start_line;
static uint8_t g_host_raster_count;
static uint8_t g_host_raster_enabled;
static const uint16_t* g_host_raster_colors;
static uint16_t g_host_scroll_display_base;
static uint8_t g_host_scroll_x;
static uint8_t g_host_scroll_y;
static uint8_t g_host_scroll_enabled;
static uint8_t g_host_screen_pen[16];
static uint8_t g_host_border_ink;
static uint8_t g_host_text_cursor_x;
static uint8_t g_host_text_cursor_y;
static char g_host_text_line[33];

#endif

static uint8_t g_music_tempo = 6;
static uint8_t g_music_counter;
static uint8_t g_music_steps;
static uint8_t g_music_index;
static uint8_t g_music_paused;
static const uint16_t* g_music_periods;
static const uint8_t* g_music_volumes;

/* SFX envelope state tracking */
typedef struct sfx_channel_state {
  uint16_t period;
  uint8_t phase;              /* 0=off, 1=attack, 2=sustain, 3=release */
  uint8_t counter;
  uint8_t current_vol;
  const cpc_sfx_envelope_t* env;
} sfx_channel_state_t;

static sfx_channel_state_t g_sfx_state[3];

int cpc_init(cpc_profile_t profile, uint16_t flags) {
#ifdef CEEPCEE_RUNTIME_USE_HW_BACKEND
  return ceepcee_hw_init((uint8_t)profile, flags);
#else
  (void)profile;
  (void)flags;
  for (uint8_t i = 0; i < 2; ++i) {
    g_host_input[i] = (cpc_input_state_t){0, 0, 0, 0, 0, 0, 0};
  }
  for (uint8_t i = 0; i < 16; ++i) {
    g_host_sprite[i] = (host_sprite_state_t){0, 0, 0};
  }
  for (uint8_t i = 0; i < 3; ++i) {
  g_host_font_id = 0;
  g_host_raster_pen = 0;
  g_host_raster_start_line = 0;
  g_host_raster_count = 0;
  g_host_raster_enabled = 0;
  g_host_raster_colors = 0;
  g_host_scroll_display_base = 0;
  g_host_scroll_x = 0;
  g_host_scroll_y = 0;
  g_host_scroll_enabled = 0;
  for (uint8_t i = 0; i < 16; ++i) {
    g_host_screen_pen[i] = 0;
  }
  g_host_border_ink = 0;
  g_host_text_cursor_x = 0;
  g_host_text_cursor_y = 0;
  for (uint8_t i = 0; i < 32; ++i) {
    g_host_text_line[i] = ' ';
  }
  g_host_text_line[32] = '\0';
    g_host_sound[i] = (host_sound_state_t){0, 0, 0};
  g_music_tempo = 6;
  g_music_counter = 0;
  g_music_steps = 0;
  g_music_index = 0;
  g_music_paused = 0;
  g_music_periods = 0;
  g_music_volumes = 0;
  }
  g_host_bank = 0;
  return 0;
#endif
}

void cpc_vblank_wait(void) {
#ifdef CEEPCEE_RUNTIME_USE_HW_BACKEND
  ceepcee_hw_vblank_wait();
#endif
}

void cpc_input_poll(void) {
#ifdef CEEPCEE_RUNTIME_USE_HW_BACKEND
  ceepcee_hw_input_poll();
#endif
}

cpc_input_state_t cpc_input_state(uint8_t player) {
#ifdef CEEPCEE_RUNTIME_USE_HW_BACKEND
  cpc_input_state_t state;
#ifdef CEEPCEE_RUNTIME_USE_HW_INPUT_RAW_API
  uint8_t raw = ceepcee_hw_input_raw(player);
  state.up = (raw & CPC_INPUT_UP_MASK) ? 1 : 0;
  state.down = (raw & CPC_INPUT_DOWN_MASK) ? 1 : 0;
  state.left = (raw & CPC_INPUT_LEFT_MASK) ? 1 : 0;
  state.right = (raw & CPC_INPUT_RIGHT_MASK) ? 1 : 0;
  state.button1 = (raw & CPC_INPUT_BUTTON1_MASK) ? 1 : 0;
  state.button2 = (raw & CPC_INPUT_BUTTON2_MASK) ? 1 : 0;
  state.start = (raw & CPC_INPUT_START_MASK) ? 1 : 0;
#else
  state.up = ceepcee_hw_input_up(player);
  state.down = ceepcee_hw_input_down(player);
  state.left = ceepcee_hw_input_left(player);
  state.right = ceepcee_hw_input_right(player);
  state.button1 = ceepcee_hw_input_button1(player);
  state.button2 = ceepcee_hw_input_button2(player);
  state.start = ceepcee_hw_input_start(player);
#endif
  return state;
#else
  if (player < 2) {
    return g_host_input[player];
  }
  return (cpc_input_state_t){0, 0, 0, 0, 0, 0, 0};
#endif
}

uint8_t cpc_input_up(uint8_t player) {
  return cpc_input_state(player).up;
}

static uint8_t cpc_input_pressed_mask(uint8_t player, uint8_t mask) {
  static uint8_t prev_mask[2];
  static uint8_t sampled_mask[2];
  cpc_input_state_t state = cpc_input_state(player);
  uint8_t current = 0;

  if (player >= 2) {
    return 0;
  }

  if (state.up) {
    current |= CPC_INPUT_UP_MASK;
  }
  if (state.down) {
    current |= CPC_INPUT_DOWN_MASK;
  }
  if (state.left) {
    current |= CPC_INPUT_LEFT_MASK;
  }
  if (state.right) {
    current |= CPC_INPUT_RIGHT_MASK;
  }
  if (state.button1) {
    current |= CPC_INPUT_BUTTON1_MASK;
  }
  if (state.button2) {
    current |= CPC_INPUT_BUTTON2_MASK;
  }
  if (state.start) {
    current |= CPC_INPUT_START_MASK;
  }

  if (current != sampled_mask[player]) {
    prev_mask[player] = sampled_mask[player];
    sampled_mask[player] = current;
  }

  return (uint8_t)((sampled_mask[player] & mask) && !(prev_mask[player] & mask));
}

uint8_t cpc_input_up_pressed(uint8_t player) {
  return cpc_input_pressed_mask(player, CPC_INPUT_UP_MASK);
}

uint8_t cpc_input_down(uint8_t player) {
  return cpc_input_state(player).down;
}

uint8_t cpc_input_down_pressed(uint8_t player) {
  return cpc_input_pressed_mask(player, CPC_INPUT_DOWN_MASK);
}

uint8_t cpc_input_left(uint8_t player) {
  return cpc_input_state(player).left;
}

uint8_t cpc_input_left_pressed(uint8_t player) {
  return cpc_input_pressed_mask(player, CPC_INPUT_LEFT_MASK);
}

uint8_t cpc_input_right(uint8_t player) {
  return cpc_input_state(player).right;
}

uint8_t cpc_input_right_pressed(uint8_t player) {
  return cpc_input_pressed_mask(player, CPC_INPUT_RIGHT_MASK);
}

uint8_t cpc_input_button1(uint8_t player) {
  return cpc_input_state(player).button1;
}

uint8_t cpc_input_button1_pressed(uint8_t player) {
  return cpc_input_pressed_mask(player, CPC_INPUT_BUTTON1_MASK);
}

uint8_t cpc_input_button2(uint8_t player) {
  return cpc_input_state(player).button2;
}

uint8_t cpc_input_button2_pressed(uint8_t player) {
  return cpc_input_pressed_mask(player, CPC_INPUT_BUTTON2_MASK);
}

uint8_t cpc_input_start(uint8_t player) {
  return cpc_input_state(player).start;
}

uint8_t cpc_input_start_pressed(uint8_t player) {
  return cpc_input_pressed_mask(player, CPC_INPUT_START_MASK);
}

void cpc_sprite_show(uint8_t sprite_id, uint8_t visible) {
#ifdef CEEPCEE_RUNTIME_USE_HW_BACKEND
  ceepcee_hw_sprite_show(sprite_id, visible);
#else
  (void)sprite_id;
  if (sprite_id < 16) {
    g_host_sprite[sprite_id].visible = visible ? 1 : 0;
  }
#endif
}

void cpc_sprite_move(uint8_t sprite_id, uint16_t x, uint16_t y) {
#ifdef CEEPCEE_RUNTIME_USE_HW_BACKEND
  ceepcee_hw_sprite_move(sprite_id, x, y);
#else
  (void)sprite_id;
  if (sprite_id < 16) {
    g_host_sprite[sprite_id].x = x;
    g_host_sprite[sprite_id].y = y;
  }
#endif
}

void cpc_sprite_pixels_set_id(uint8_t sprite_id, const uint8_t* pixels) {
#ifdef CEEPCEE_RUNTIME_USE_HW_BACKEND
  ceepcee_hw_sprite_pixels_set_id(sprite_id, pixels);
#else
  (void)sprite_id;
  (void)pixels;
#endif
}

uint8_t cpc_sprite_collides(uint8_t sprite_a, uint8_t sprite_b, uint16_t tolerance) {
#ifdef CEEPCEE_RUNTIME_USE_HW_BACKEND
  return ceepcee_hw_sprite_collides(sprite_a, sprite_b, tolerance);
#else
  uint16_t dx;
  uint16_t dy;
  uint16_t threshold;

  if (sprite_a >= 16 || sprite_b >= 16) {
    return 0;
  }

  if (!g_host_sprite[sprite_a].visible || !g_host_sprite[sprite_b].visible) {
    return 0;
  }

  dx = (g_host_sprite[sprite_a].x >= g_host_sprite[sprite_b].x)
      ? (uint16_t)(g_host_sprite[sprite_a].x - g_host_sprite[sprite_b].x)
      : (uint16_t)(g_host_sprite[sprite_b].x - g_host_sprite[sprite_a].x);
  dy = (g_host_sprite[sprite_a].y >= g_host_sprite[sprite_b].y)
      ? (uint16_t)(g_host_sprite[sprite_a].y - g_host_sprite[sprite_b].y)
      : (uint16_t)(g_host_sprite[sprite_b].y - g_host_sprite[sprite_a].y);
  threshold = (uint16_t)(16u + tolerance);

  return (uint8_t)((dx < threshold) && (dy < threshold));
#endif
}

static const uint8_t* cpc_sw_sprite_phase_data(const cpc_sw_sprite_variant_t* variant, const uint8_t* base, uint8_t phase) {
  uint16_t phase_size;

  if (!variant || !base) {
    return 0;
  }

  if (variant->phase_count <= 1 || phase == 0) {
    return base;
  }

  if (phase >= variant->phase_count) {
    return base;
  }

  phase_size = (uint16_t)variant->stride_bytes * (uint16_t)variant->height_lines;
  return base + (phase_size * (uint16_t)phase);
}

uint8_t cpc_sw_sprite_pixels_per_byte(cpc_sprite_encoding_t encoding) {
  switch (encoding) {
    case CPC_SPRITE_ENCODING_MODE0:
      return 2;

    case CPC_SPRITE_ENCODING_MODE1:
      return 4;

    case CPC_SPRITE_ENCODING_MODE2:
      return 8;

    default:
      return 0;
  }
}

uint8_t cpc_sw_sprite_resolve_x(const cpc_sw_sprite_asset_t* asset, cpc_sprite_encoding_t encoding, uint8_t source_x_pixels, cpc_sw_sprite_x_resolution_t* out_resolution) {
  const cpc_sw_sprite_variant_t* variant = cpc_sw_sprite_variant_for_encoding(asset, encoding);
  uint8_t pixels_per_byte = cpc_sw_sprite_pixels_per_byte(encoding);
  uint8_t phase_count;

  if (!variant || !out_resolution || pixels_per_byte == 0) {
    return 0;
  }

  out_resolution->source_x_bytes = (uint8_t)(source_x_pixels / pixels_per_byte);
  out_resolution->phase = (uint8_t)(source_x_pixels % pixels_per_byte);

  if (out_resolution->source_x_bytes >= variant->width_bytes) {
    return 0;
  }

  phase_count = variant->phase_count == 0 ? 1 : variant->phase_count;
  if (out_resolution->phase >= phase_count) {
    return 0;
  }

  return 1;
}

uint8_t cpc_sw_sprite_draw_opaque_pixels_window(const cpc_sw_sprite_asset_t* asset, cpc_sprite_encoding_t encoding, uint8_t source_x_pixels, uint8_t source_y_lines, uint16_t screen_addr, uint8_t draw_width_bytes, uint8_t draw_height_lines) {
  cpc_sw_sprite_x_resolution_t x_resolution;

  if (!cpc_sw_sprite_resolve_x(asset, encoding, source_x_pixels, &x_resolution)) {
    return 0;
  }

  return cpc_sw_sprite_draw_opaque_window(asset, encoding, x_resolution.phase, screen_addr, x_resolution.source_x_bytes, source_y_lines, draw_width_bytes, draw_height_lines);
}

uint8_t cpc_sw_sprite_draw_masked_pixels_window(const cpc_sw_sprite_asset_t* asset, cpc_sprite_encoding_t encoding, uint8_t source_x_pixels, uint8_t source_y_lines, uint16_t screen_addr, uint8_t draw_width_bytes, uint8_t draw_height_lines) {
  cpc_sw_sprite_x_resolution_t x_resolution;

  if (!cpc_sw_sprite_resolve_x(asset, encoding, source_x_pixels, &x_resolution)) {
    return 0;
  }

  return cpc_sw_sprite_draw_masked_window(asset, encoding, x_resolution.phase, screen_addr, x_resolution.source_x_bytes, source_y_lines, draw_width_bytes, draw_height_lines);
}

static uint8_t cpc_sw_sprite_clip_dimension(uint8_t clip_size, uint8_t sprite_size) {
  if (clip_size == 0 || clip_size > sprite_size) {
    return sprite_size;
  }

  return clip_size;
}

static uint8_t cpc_sw_sprite_window_dimension(uint8_t source_offset, uint8_t draw_size, uint8_t sprite_size) {
  uint8_t remaining;

  if (source_offset >= sprite_size) {
    return 0;
  }

  remaining = (uint8_t)(sprite_size - source_offset);
  if (draw_size == 0 || draw_size > remaining) {
    return remaining;
  }

  return draw_size;
}

static const uint8_t* cpc_sw_sprite_window_data(const cpc_sw_sprite_variant_t* variant, const uint8_t* base, uint8_t source_x_bytes, uint8_t source_y_lines) {
  uint16_t row_offset;

  if (!variant || !base) {
    return 0;
  }

  if (source_x_bytes >= variant->stride_bytes || source_y_lines >= variant->height_lines) {
    return 0;
  }

  row_offset = (uint16_t)source_y_lines * (uint16_t)variant->stride_bytes;
  return base + row_offset + (uint16_t)source_x_bytes;
}

static uint8_t cpc_sw_sprite_draw_selected_opaque(const cpc_sw_sprite_variant_t* variant, cpc_sprite_encoding_t encoding, const uint8_t* pixels, uint16_t screen_addr, uint8_t width_bytes, uint8_t height_lines) {
#ifdef CEEPCEE_RUNTIME_USE_HW_BACKEND
  if (!variant || !pixels || width_bytes == 0 || height_lines == 0) {
    return 0;
  }

  switch (encoding) {
    case CPC_SPRITE_ENCODING_MODE0:
    case CPC_SPRITE_ENCODING_MODE1:
    case CPC_SPRITE_ENCODING_MODE2:
      cpc_sw_sprite_draw_opaque_mode0(pixels, width_bytes, height_lines, screen_addr, variant->stride_bytes);
      return 1;

    default:
      return 0;
  }
#else
  (void)variant;
  (void)encoding;
  (void)pixels;
  (void)screen_addr;
  (void)width_bytes;
  (void)height_lines;
  return 0;
#endif
}

static uint8_t cpc_sw_sprite_draw_selected_masked(const cpc_sw_sprite_variant_t* variant, cpc_sprite_encoding_t encoding, const uint8_t* pixels, const uint8_t* masks, uint16_t screen_addr, uint8_t width_bytes, uint8_t height_lines) {
#ifdef CEEPCEE_RUNTIME_USE_HW_BACKEND
  if (!variant || !pixels || !masks || width_bytes == 0 || height_lines == 0) {
    return 0;
  }

  switch (encoding) {
    case CPC_SPRITE_ENCODING_MODE0:
    case CPC_SPRITE_ENCODING_MODE1:
    case CPC_SPRITE_ENCODING_MODE2:
      cpc_sw_sprite_draw_masked_mode0(pixels, masks, width_bytes, height_lines, screen_addr, variant->stride_bytes);
      return 1;

    default:
      return 0;
  }
#else
  (void)variant;
  (void)encoding;
  (void)pixels;
  (void)masks;
  (void)screen_addr;
  (void)width_bytes;
  (void)height_lines;
  return 0;
#endif
}

uint8_t cpc_sw_sprite_draw_opaque(const cpc_sw_sprite_asset_t* asset, cpc_sprite_encoding_t encoding, uint8_t phase, uint16_t screen_addr) {
  const cpc_sw_sprite_variant_t* variant = cpc_sw_sprite_variant_for_encoding(asset, encoding);
  const uint8_t* pixels = cpc_sw_sprite_phase_data(variant, variant ? variant->pixels : 0, phase);

  if (!variant || !pixels) {
    return 0;
  }

  return cpc_sw_sprite_draw_selected_opaque(variant, encoding, pixels, screen_addr, variant->width_bytes, variant->height_lines);
}

uint8_t cpc_sw_sprite_draw_masked(const cpc_sw_sprite_asset_t* asset, cpc_sprite_encoding_t encoding, uint8_t phase, uint16_t screen_addr) {
  const cpc_sw_sprite_variant_t* variant = cpc_sw_sprite_variant_for_encoding(asset, encoding);
  const uint8_t* pixels = cpc_sw_sprite_phase_data(variant, variant ? variant->pixels : 0, phase);
  const uint8_t* masks = cpc_sw_sprite_phase_data(variant, variant ? variant->masks : 0, phase);

  if (!variant || !pixels || !masks) {
    return 0;
  }

  return cpc_sw_sprite_draw_selected_masked(variant, encoding, pixels, masks, screen_addr, variant->width_bytes, variant->height_lines);
}

uint8_t cpc_sw_sprite_draw_opaque_window(const cpc_sw_sprite_asset_t* asset, cpc_sprite_encoding_t encoding, uint8_t phase, uint16_t screen_addr, uint8_t source_x_bytes, uint8_t source_y_lines, uint8_t draw_width_bytes, uint8_t draw_height_lines) {
  const cpc_sw_sprite_variant_t* variant = cpc_sw_sprite_variant_for_encoding(asset, encoding);
  const uint8_t* phase_pixels = cpc_sw_sprite_phase_data(variant, variant ? variant->pixels : 0, phase);
  const uint8_t* pixels;
  uint8_t width_bytes;
  uint8_t height_lines;

  if (!variant || !phase_pixels) {
    return 0;
  }

  pixels = cpc_sw_sprite_window_data(variant, phase_pixels, source_x_bytes, source_y_lines);
  if (!pixels) {
    return 0;
  }

  width_bytes = cpc_sw_sprite_window_dimension(source_x_bytes, draw_width_bytes, variant->width_bytes);
  height_lines = cpc_sw_sprite_window_dimension(source_y_lines, draw_height_lines, variant->height_lines);

  return cpc_sw_sprite_draw_selected_opaque(variant, encoding, pixels, screen_addr, width_bytes, height_lines);
}

uint8_t cpc_sw_sprite_draw_masked_window(const cpc_sw_sprite_asset_t* asset, cpc_sprite_encoding_t encoding, uint8_t phase, uint16_t screen_addr, uint8_t source_x_bytes, uint8_t source_y_lines, uint8_t draw_width_bytes, uint8_t draw_height_lines) {
  const cpc_sw_sprite_variant_t* variant = cpc_sw_sprite_variant_for_encoding(asset, encoding);
  const uint8_t* phase_pixels = cpc_sw_sprite_phase_data(variant, variant ? variant->pixels : 0, phase);
  const uint8_t* phase_masks = cpc_sw_sprite_phase_data(variant, variant ? variant->masks : 0, phase);
  const uint8_t* pixels;
  const uint8_t* masks;
  uint8_t width_bytes;
  uint8_t height_lines;

  if (!variant || !phase_pixels || !phase_masks) {
    return 0;
  }

  pixels = cpc_sw_sprite_window_data(variant, phase_pixels, source_x_bytes, source_y_lines);
  masks = cpc_sw_sprite_window_data(variant, phase_masks, source_x_bytes, source_y_lines);
  if (!pixels || !masks) {
    return 0;
  }

  width_bytes = cpc_sw_sprite_window_dimension(source_x_bytes, draw_width_bytes, variant->width_bytes);
  height_lines = cpc_sw_sprite_window_dimension(source_y_lines, draw_height_lines, variant->height_lines);

  return cpc_sw_sprite_draw_selected_masked(variant, encoding, pixels, masks, screen_addr, width_bytes, height_lines);
}

uint8_t cpc_sw_sprite_draw_opaque_clipped(const cpc_sw_sprite_asset_t* asset, cpc_sprite_encoding_t encoding, uint8_t phase, uint16_t screen_addr, uint8_t clip_width_bytes, uint8_t clip_height_lines) {
  const cpc_sw_sprite_variant_t* variant = cpc_sw_sprite_variant_for_encoding(asset, encoding);

  if (!variant) {
    return 0;
  }

  return cpc_sw_sprite_draw_opaque_window(asset, encoding, phase, screen_addr, 0, 0, cpc_sw_sprite_clip_dimension(clip_width_bytes, variant->width_bytes), cpc_sw_sprite_clip_dimension(clip_height_lines, variant->height_lines));
}

uint8_t cpc_sw_sprite_draw_masked_clipped(const cpc_sw_sprite_asset_t* asset, cpc_sprite_encoding_t encoding, uint8_t phase, uint16_t screen_addr, uint8_t clip_width_bytes, uint8_t clip_height_lines) {
  const cpc_sw_sprite_variant_t* variant = cpc_sw_sprite_variant_for_encoding(asset, encoding);

  if (!variant) {
    return 0;
  }

  return cpc_sw_sprite_draw_masked_window(asset, encoding, phase, screen_addr, 0, 0, cpc_sw_sprite_clip_dimension(clip_width_bytes, variant->width_bytes), cpc_sw_sprite_clip_dimension(clip_height_lines, variant->height_lines));
}

void cpc_sound_tone(uint8_t channel, uint16_t period, uint8_t volume) {
#ifdef CEEPCEE_RUNTIME_USE_HW_BACKEND
  ceepcee_hw_sound_tone(channel, period, volume);
#else
  (void)channel;
  if (channel < 3) {
    g_host_sound[channel].period = period;
    g_host_sound[channel].volume = volume;
    g_host_sound[channel].active = 1;
  }
#endif
}

void cpc_sound_silence(uint8_t channel) {
#ifdef CEEPCEE_RUNTIME_USE_HW_BACKEND
  ceepcee_hw_sound_silence(channel);
#else
  (void)channel;
  if (channel < 3) {
    g_host_sound[channel].active = 0;
    g_host_sound[channel].volume = 0;
  }
#endif
}
/* Sound effect presets and playback */

void cpc_sound_play_sfx(cpc_sfx_preset_t preset, uint8_t channel) {
  uint16_t period;
  uint8_t volume;

  switch (preset) {
    case CPC_SFX_BEEP:
      period = 100;
      volume = 15;
      break;
    case CPC_SFX_BOOP:
      period = 300;
      volume = 12;
      break;
    case CPC_SFX_CHIRP:
      period = 400;
      volume = 10;
      break;
    case CPC_SFX_BUZZ:
      period = 150;
      volume = 8;
      break;
    default:
      period = 200;
      volume = 10;
  }

  cpc_sound_tone(channel, period, volume);
}

void cpc_sound_play_sfx_custom(uint16_t period, uint8_t volume, uint8_t duration, uint8_t channel) {
  (void)duration;
  cpc_sound_tone(channel, period, volume & 0x0F);
}

void cpc_sound_play_sfx_envelope(uint16_t period, const cpc_sfx_envelope_t* env, uint8_t channel) {
  if (channel >= 3 || !env) {
    return;
  }

  sfx_channel_state_t* ch = &g_sfx_state[channel];
  ch->period = period;
  ch->env = env;
  ch->phase = 1;
  ch->counter = 0;
  ch->current_vol = env->peak_vol;

  cpc_sound_tone(channel, period, env->peak_vol);
}

void cpc_sound_update_envelopes(void) {
  for (uint8_t ch = 0; ch < 3; ++ch) {
    sfx_channel_state_t* state = &g_sfx_state[ch];
    if (!state->env || state->phase == 0) {
      continue;
    }

    ++state->counter;

    switch (state->phase) {
      case 1: /* attack */
        if (state->counter >= state->env->attack) {
          state->phase = 2;
          state->counter = 0;
          state->current_vol = state->env->sustain_vol;
          cpc_sound_tone(ch, state->period, state->env->sustain_vol);
        }
        break;

      case 2: /* sustain */
        if (state->counter >= 120) { /* Default sustain ~2 seconds */
          state->phase = 3;
          state->counter = 0;
        }
        break;

      case 3: /* release */
        if (state->counter >= state->env->release) {
          state->phase = 0;
          state->counter = 0;
          cpc_sound_silence(ch);
        }
        break;
    }
  }
}

void cpc_font_select(uint8_t font_id) {
#ifndef CEEPCEE_RUNTIME_USE_HW_BACKEND
  g_host_font_id = font_id;
#else
  (void)font_id;
#endif
}

void cpc_pen_set(uint8_t pen, uint8_t ink) {
#ifdef CEEPCEE_RUNTIME_USE_HW_BACKEND
  ceepcee_hw_pen_set((uint8_t)(pen & 0x0F), ink);
#else
  if (pen < 16) {
    g_host_screen_pen[pen] = ink;
  }
#endif
}

void cpc_border_set(uint8_t ink) {
#ifndef CEEPCEE_RUNTIME_USE_HW_BACKEND
  g_host_border_ink = ink;
#else
  (void)ink;
#endif
}

void cpc_raster_set_program(uint8_t pen, uint8_t start_line, const uint16_t* colors, uint8_t count) {
  if (!colors || count == 0) {
    cpc_raster_disable();
    return;
  }
#ifdef CEEPCEE_RUNTIME_USE_HW_BACKEND
  ceepcee_hw_raster_set_program((uint8_t)(pen & 0x0F), start_line, colors, count);
#else
  g_host_raster_pen = (uint8_t)(pen & 0x0F);
  g_host_raster_start_line = start_line;
  g_host_raster_count = count;
  g_host_raster_colors = colors;
  g_host_raster_enabled = 1;
#endif
}

void cpc_raster_disable(void) {
#ifdef CEEPCEE_RUNTIME_USE_HW_BACKEND
  ceepcee_hw_raster_disable();
#else
  g_host_raster_enabled = 0;
  g_host_raster_count = 0;
  g_host_raster_colors = 0;
#endif
}

void cpc_scroll_set_display_base(uint16_t crtc_offset_chars) {
#ifdef CEEPCEE_RUNTIME_USE_HW_BACKEND
  ceepcee_hw_scroll_set_display_base(crtc_offset_chars);
#else
  g_host_scroll_display_base = crtc_offset_chars;
#endif
}

void cpc_scroll_set_fine(uint8_t x_offset, uint8_t y_offset) {
#ifdef CEEPCEE_RUNTIME_USE_HW_BACKEND
  ceepcee_hw_scroll_set_fine((uint8_t)(x_offset & 0x0F), (uint8_t)(y_offset & 0x0F));
#else
  g_host_scroll_x = (uint8_t)(x_offset & 0x0F);
  g_host_scroll_y = (uint8_t)(y_offset & 0x0F);
  g_host_scroll_enabled = 1;
#endif
}

void cpc_scroll_disable(void) {
#ifdef CEEPCEE_RUNTIME_USE_HW_BACKEND
  ceepcee_hw_scroll_disable();
#else
  g_host_scroll_enabled = 0;
#endif
}

void cpc_scroll_set(uint16_t crtc_offset_chars, uint8_t pixel_offset) {
  cpc_scroll_set_display_base(crtc_offset_chars);
  cpc_scroll_set_fine(pixel_offset, 0);
}

void cpc_text_set_cursor(uint8_t col, uint8_t row) {
#ifndef CEEPCEE_RUNTIME_USE_HW_BACKEND
  g_host_text_cursor_x = (uint8_t)(col % 32);
  g_host_text_cursor_y = row;
#else
  (void)col;
  (void)row;
#endif
}

void cpc_text_clear(void) {
#ifndef CEEPCEE_RUNTIME_USE_HW_BACKEND
  for (uint8_t i = 0; i < 32; ++i) {
    g_host_text_line[i] = ' ';
  }
  g_host_text_cursor_x = 0;
  g_host_text_cursor_y = 0;
#endif
}

void cpc_text_putc(uint8_t ch) {
#ifndef CEEPCEE_RUNTIME_USE_HW_BACKEND
  if (g_host_text_cursor_x >= 32) {
    g_host_text_cursor_x = 0;
  }
  g_host_text_line[g_host_text_cursor_x] = (char)ch;
  g_host_text_cursor_x = (uint8_t)((g_host_text_cursor_x + 1U) % 32U);
#else
  (void)ch;
#endif
}

void cpc_text_print(const char* text) {
  if (!text) {
    return;
  }
  while (*text) {
    cpc_text_putc((uint8_t)*text++);
  }
}

void cpc_text_print_at(uint8_t col, uint8_t row, const char* text) {
  cpc_text_clear();
  cpc_text_set_cursor(col, row);
  cpc_text_print(text);
  cpc_text_render_custom(0, 4, 5, 0xC000);
}

void cpc_text_render_custom(const uint16_t* glyph_ptrs, uint8_t char_width, uint8_t char_height, uint16_t screen_addr) {
  /* Placeholder for text rendering.
     In hardware mode, this would composite glyph data to screen RAM.
     In host mode, this is a no-op for now.
  */
  (void)glyph_ptrs;
  (void)char_width;
  (void)char_height;
  (void)screen_addr;
}

void cpc_sound_set_tempo(uint8_t ticks_per_step) {
  g_music_tempo = (ticks_per_step == 0) ? 1 : ticks_per_step;
}

void cpc_music_play(const uint16_t* periods, const uint8_t* volumes, uint8_t steps) {
  g_music_periods = periods;
  g_music_volumes = volumes;
  g_music_steps = steps;
  g_music_index = 0;
  g_music_counter = 0;
  g_music_paused = 0;
}

void cpc_music_stop(void) {
  g_music_paused = 1;
  g_music_counter = 0;
  g_music_index = 0;
  cpc_sound_silence(0);
}

void cpc_music_toggle(void) {
  if (g_music_steps == 0 || !g_music_periods || !g_music_volumes) {
    return;
  }
  if (g_music_paused) {
    g_music_paused = 0;
    g_music_counter = 0;
    g_music_index = 0;
  } else {
    cpc_music_stop();
  }
}

void cpc_music_tick(void) {
  if (g_music_steps == 0 || !g_music_periods || !g_music_volumes || g_music_paused) {
    return;
  }
  if (g_music_counter > 0) {
    --g_music_counter;
    return;
  }
  if (g_music_index >= g_music_steps) {
    g_music_index = 0;
  }
  if (g_music_periods[g_music_index] == 0 || g_music_volumes[g_music_index] == 0) {
    cpc_sound_silence(0);
  } else {
    cpc_sound_tone(0, g_music_periods[g_music_index], (uint8_t)(g_music_volumes[g_music_index] & 0x0F));
  }
  g_music_counter = (g_music_tempo > 0) ? (uint8_t)(g_music_tempo - 1) : 0;
  ++g_music_index;
}

void cpc_bank_select(uint8_t bank_id) {
#ifdef CEEPCEE_RUNTIME_USE_HW_BACKEND
  ceepcee_hw_bank_select(bank_id);
#else
  (void)bank_id;
  g_host_bank = bank_id;
#endif
}

void cpc_bank_disable(void) {
#ifdef CEEPCEE_RUNTIME_USE_HW_BACKEND
  ceepcee_hw_bank_disable();
#else
  g_host_bank = 0;
#endif
}
