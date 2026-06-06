#ifndef CEEPCEE_RUNTIME_H
#define CEEPCEE_RUNTIME_H

#ifdef __CEEPCEE__

#include <stdint.h>

typedef enum cpc_profile {
  CPC_PROFILE_64K = 0,
  CPC_PROFILE_128K = 1,
  CPC_PROFILE_GX4000 = 2
} cpc_profile_t;

typedef enum cpc_ink {
  CPC_INK_BLACK = 0,
  CPC_INK_BLUE = 1,
  CPC_INK_BRIGHT_BLUE = 2,
  CPC_INK_RED = 3,
  CPC_INK_MAGENTA = 4,
  CPC_INK_MAUVE = 5,
  CPC_INK_BRIGHT_RED = 6,
  CPC_INK_PURPLE = 7,
  CPC_INK_BRIGHT_MAGENTA = 8,
  CPC_INK_GREEN = 9,
  CPC_INK_CYAN = 10,
  CPC_INK_SKY_BLUE = 11,
  CPC_INK_YELLOW = 12,
  CPC_INK_WHITE = 13,
  CPC_INK_PASTEL_BLUE = 14,
  CPC_INK_ORANGE = 15,
  CPC_INK_PINK = 16,
  CPC_INK_PASTEL_MAGENTA = 17,
  CPC_INK_BRIGHT_GREEN = 18,
  CPC_INK_SEA_GREEN = 19,
  CPC_INK_BRIGHT_CYAN = 20,
  CPC_INK_LIME = 21,
  CPC_INK_PASTEL_GREEN = 22,
  CPC_INK_PASTEL_CYAN = 23,
  CPC_INK_BRIGHT_YELLOW = 24,
  CPC_INK_PASTEL_YELLOW = 25,
  CPC_INK_BRIGHT_WHITE = 26
} cpc_ink_t;

enum {
  CPC_INIT_SCREEN_MODE_MASK = 3,
  CPC_INIT_SCREEN_MODE_0 = 0,
  CPC_INIT_SCREEN_MODE_1 = 1,
  CPC_INIT_SCREEN_MODE_2 = 2
};

typedef struct cpc_input_state {
  uint8_t up;
  uint8_t down;
  uint8_t left;
  uint8_t right;
  uint8_t button1;
  uint8_t button2;
  uint8_t start;
} cpc_input_state_t;

enum {
  CPC_INPUT_UP_MASK = 1,
  CPC_INPUT_DOWN_MASK = 2,
  CPC_INPUT_LEFT_MASK = 4,
  CPC_INPUT_RIGHT_MASK = 8,
  CPC_INPUT_BUTTON1_MASK = 16,
  CPC_INPUT_BUTTON2_MASK = 32,
  CPC_INPUT_START_MASK = 64
};

typedef enum cpc_sprite_encoding {
  CPC_SPRITE_ENCODING_MODE0 = 0,
  CPC_SPRITE_ENCODING_MODE1 = 1,
  CPC_SPRITE_ENCODING_MODE2 = 2
} cpc_sprite_encoding_t;

typedef struct cpc_sw_sprite_variant {
  const uint8_t* pixels;
  const uint8_t* masks;
  uint8_t width_bytes;
  uint8_t height_lines;
  uint8_t stride_bytes;
  uint8_t phase_count;
} cpc_sw_sprite_variant_t;

typedef struct cpc_sw_sprite_asset {
  const cpc_sw_sprite_variant_t* mode0;
  const cpc_sw_sprite_variant_t* mode1;
  const cpc_sw_sprite_variant_t* mode2;
} cpc_sw_sprite_asset_t;

typedef struct cpc_sw_sprite_x_resolution {
  uint8_t source_x_bytes;
  uint8_t phase;
} cpc_sw_sprite_x_resolution_t;

#define cpc_sprite_encoding_from_screen_mode(screen_mode) ((cpc_sprite_encoding_t)((screen_mode) & CPC_INIT_SCREEN_MODE_MASK))

#define cpc_sw_sprite_variant_for_encoding(asset, encoding) (((asset) == 0) ? 0 : ((encoding) == CPC_SPRITE_ENCODING_MODE1 ? (asset)->mode1 : ((encoding) == CPC_SPRITE_ENCODING_MODE2 ? (asset)->mode2 : (asset)->mode0)))

extern int cpc_init(cpc_profile_t profile, uint16_t flags);
extern void cpc_vblank_wait(void);

extern void cpc_input_poll(void);
extern cpc_input_state_t cpc_input_state(uint8_t player);
extern uint8_t cpc_input_up(uint8_t player);
extern uint8_t cpc_input_up_pressed(uint8_t player);
extern uint8_t cpc_input_down(uint8_t player);
extern uint8_t cpc_input_down_pressed(uint8_t player);
extern uint8_t cpc_input_left(uint8_t player);
extern uint8_t cpc_input_left_pressed(uint8_t player);
extern uint8_t cpc_input_right(uint8_t player);
extern uint8_t cpc_input_right_pressed(uint8_t player);
extern uint8_t cpc_input_button1(uint8_t player);
extern uint8_t cpc_input_button1_pressed(uint8_t player);
extern uint8_t cpc_input_button2(uint8_t player);
extern uint8_t cpc_input_button2_pressed(uint8_t player);
extern uint8_t cpc_input_start(uint8_t player);
extern uint8_t cpc_input_start_pressed(uint8_t player);

extern void cpc_sprite_show(uint8_t sprite_id, uint8_t visible);
extern void cpc_sprite_move(uint8_t sprite_id, uint16_t x, uint16_t y);
extern void cpc_sprite_pixels_set_id(uint8_t sprite_id, const uint8_t* pixels);
extern uint8_t cpc_sprite_collides(uint8_t sprite_a, uint8_t sprite_b, uint16_t tolerance);
extern void cpc_asic_unlock(void);
extern void cpc_asic_lock(void);
extern uint8_t cpc_sw_sprite_pixels_per_byte(cpc_sprite_encoding_t encoding);
extern uint8_t cpc_sw_sprite_resolve_x(const cpc_sw_sprite_asset_t* asset, cpc_sprite_encoding_t encoding, uint8_t source_x_pixels, cpc_sw_sprite_x_resolution_t* out_resolution);
extern uint8_t cpc_sw_sprite_draw_opaque_pixels_window(const cpc_sw_sprite_asset_t* asset, cpc_sprite_encoding_t encoding, uint8_t source_x_pixels, uint8_t source_y_lines, uint16_t screen_addr, uint8_t draw_width_bytes, uint8_t draw_height_lines);
extern uint8_t cpc_sw_sprite_draw_masked_pixels_window(const cpc_sw_sprite_asset_t* asset, cpc_sprite_encoding_t encoding, uint8_t source_x_pixels, uint8_t source_y_lines, uint16_t screen_addr, uint8_t draw_width_bytes, uint8_t draw_height_lines);
extern uint8_t cpc_sw_sprite_draw_opaque(const cpc_sw_sprite_asset_t* asset, cpc_sprite_encoding_t encoding, uint8_t phase, uint16_t screen_addr);
extern uint8_t cpc_sw_sprite_draw_masked(const cpc_sw_sprite_asset_t* asset, cpc_sprite_encoding_t encoding, uint8_t phase, uint16_t screen_addr);
extern uint8_t cpc_sw_sprite_draw_opaque_window(const cpc_sw_sprite_asset_t* asset, cpc_sprite_encoding_t encoding, uint8_t phase, uint16_t screen_addr, uint8_t source_x_bytes, uint8_t source_y_lines, uint8_t draw_width_bytes, uint8_t draw_height_lines);
extern uint8_t cpc_sw_sprite_draw_masked_window(const cpc_sw_sprite_asset_t* asset, cpc_sprite_encoding_t encoding, uint8_t phase, uint16_t screen_addr, uint8_t source_x_bytes, uint8_t source_y_lines, uint8_t draw_width_bytes, uint8_t draw_height_lines);
extern uint8_t cpc_sw_sprite_draw_opaque_clipped(const cpc_sw_sprite_asset_t* asset, cpc_sprite_encoding_t encoding, uint8_t phase, uint16_t screen_addr, uint8_t clip_width_bytes, uint8_t clip_height_lines);
extern uint8_t cpc_sw_sprite_draw_masked_clipped(const cpc_sw_sprite_asset_t* asset, cpc_sprite_encoding_t encoding, uint8_t phase, uint16_t screen_addr, uint8_t clip_width_bytes, uint8_t clip_height_lines);
extern void cpc_sw_sprite_draw_opaque_mode0(const uint8_t* pixels, uint8_t width_bytes, uint8_t height_lines, uint16_t screen_addr, uint8_t source_stride);
extern void cpc_sw_sprite_draw_masked_mode0(const uint8_t* pixels, const uint8_t* masks, uint8_t width_bytes, uint8_t height_lines, uint16_t screen_addr, uint8_t source_stride);

extern void cpc_sound_tone(uint8_t channel, uint16_t period, uint8_t volume);
extern void cpc_sound_silence(uint8_t channel);

typedef enum cpc_sfx_preset {
  CPC_SFX_BEEP = 0,
  CPC_SFX_BOOP = 1,
  CPC_SFX_CHIRP = 2,
  CPC_SFX_BUZZ = 3
} cpc_sfx_preset_t;

extern void cpc_sound_play_sfx(cpc_sfx_preset_t preset, uint8_t channel);
extern void cpc_sound_play_sfx_custom(uint16_t period, uint8_t volume, uint8_t duration, uint8_t channel);
extern void cpc_sound_set_tempo(uint8_t ticks_per_step);

extern void cpc_font_select(uint8_t font_id);
extern void cpc_raster_set_program(uint8_t pen, uint8_t start_line, const uint16_t* colors, uint8_t count);
extern void cpc_raster_disable(void);
extern void cpc_raster_set_line_handler(uint8_t line, void (*handler)(void));
extern void cpc_raster_clear_line_handler(uint8_t line);
extern uint8_t cpc_raster_get_current_line(void);
extern void cpc_pen_set(uint8_t pen, uint8_t ink);
extern void cpc_border_set(uint8_t ink);
extern void cpc_palette_set(const uint8_t* inks);
extern void cpc_palette_set_plus(const uint16_t* colors);
extern void cpc_screen_clear_mode0(uint8_t fill_byte);
extern void cpc_tilemap_init(uint8_t width_tiles, uint8_t height_tiles);
extern void cpc_tilemap_set_data(const uint8_t* tilemap_data);
extern void cpc_tilemap_draw(const uint8_t* tiles, const uint8_t* tilemap, uint8_t map_width_tiles, uint8_t view_x_tiles, uint8_t view_y_tiles);
extern uint8_t cpc_tilemap_get_tile(uint8_t x_tiles, uint8_t y_tiles);
extern void cpc_tilemap_set_tile(uint8_t x_tiles, uint8_t y_tiles, uint8_t tile_id);
extern void cpc_tilemap_draw_viewport(const uint8_t* tiles, uint16_t view_x_tiles, uint16_t view_y_tiles);
extern void cpc_tilemap_clear(uint8_t tile_id);
extern void cpc_scroll_set_display_base(uint16_t crtc_offset_chars);
extern void cpc_scroll_set_fine(uint8_t x_offset, uint8_t y_offset);
extern void cpc_scroll_disable(void);
extern void cpc_scroll_set(uint16_t crtc_offset_chars, uint8_t pixel_offset);
extern void cpc_split_set(uint8_t line, uint16_t top_crtc_base_raw, uint16_t bottom_crtc_base_raw);
extern void cpc_split_disable(void);
extern void cpc_crtc_set_register(uint8_t reg, uint8_t value);
extern void cpc_text_set_ink(uint8_t ink);
extern void cpc_text_set_paper(uint8_t ink);
extern void cpc_text_set_cursor(uint8_t col, uint8_t row);
extern uint8_t cpc_text_get_char_width(void);
extern uint8_t cpc_text_get_char_height(void);
extern uint8_t cpc_text_get_row_advance(void);
extern void cpc_text_clear(void);
extern void cpc_text_putc(uint8_t ch);
extern void cpc_text_print(const char* text);
extern void cpc_text_print_at(uint8_t col, uint8_t row, const char* text);
extern void cpc_text_print_at_px(uint16_t x_px, uint16_t y_px, const char* text);
extern void cpc_text_render_custom(const uint16_t* glyph_ptrs, uint8_t char_width, uint8_t char_height, uint16_t screen_addr);

typedef struct cpc_sfx_envelope {
  uint8_t attack;
  uint8_t peak_vol;
  uint8_t sustain_vol;
  uint8_t release;
} cpc_sfx_envelope_t;

extern void cpc_sound_play_sfx_envelope(uint16_t period, const cpc_sfx_envelope_t* env, uint8_t channel);
extern void cpc_music_play(const uint16_t* periods, const uint8_t* volumes, uint8_t steps);
extern void cpc_music_stop(void);
extern void cpc_music_toggle(void);
extern void cpc_music_tick(void);

extern void cpc_bank_select(uint8_t bank_id);
extern void cpc_bank_disable(void);

#else

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef enum cpc_profile {
  CPC_PROFILE_64K = 0,
  CPC_PROFILE_128K = 1,
  CPC_PROFILE_GX4000 = 2
} cpc_profile_t;

typedef enum cpc_ink {
  CPC_INK_BLACK = 0,
  CPC_INK_BLUE = 1,
  CPC_INK_BRIGHT_BLUE = 2,
  CPC_INK_RED = 3,
  CPC_INK_MAGENTA = 4,
  CPC_INK_MAUVE = 5,
  CPC_INK_BRIGHT_RED = 6,
  CPC_INK_PURPLE = 7,
  CPC_INK_BRIGHT_MAGENTA = 8,
  CPC_INK_GREEN = 9,
  CPC_INK_CYAN = 10,
  CPC_INK_SKY_BLUE = 11,
  CPC_INK_YELLOW = 12,
  CPC_INK_WHITE = 13,
  CPC_INK_PASTEL_BLUE = 14,
  CPC_INK_ORANGE = 15,
  CPC_INK_PINK = 16,
  CPC_INK_PASTEL_MAGENTA = 17,
  CPC_INK_BRIGHT_GREEN = 18,
  CPC_INK_SEA_GREEN = 19,
  CPC_INK_BRIGHT_CYAN = 20,
  CPC_INK_LIME = 21,
  CPC_INK_PASTEL_GREEN = 22,
  CPC_INK_PASTEL_CYAN = 23,
  CPC_INK_BRIGHT_YELLOW = 24,
  CPC_INK_PASTEL_YELLOW = 25,
  CPC_INK_BRIGHT_WHITE = 26
} cpc_ink_t;

enum {
  CPC_INIT_SCREEN_MODE_MASK = 0x0003,
  CPC_INIT_SCREEN_MODE_0 = 0x0000,
  CPC_INIT_SCREEN_MODE_1 = 0x0001,
  CPC_INIT_SCREEN_MODE_2 = 0x0002
};

typedef struct cpc_input_state {
  uint8_t up;
  uint8_t down;
  uint8_t left;
  uint8_t right;
  uint8_t button1;
  uint8_t button2;
  uint8_t start;
} cpc_input_state_t;

enum {
  CPC_INPUT_UP_MASK = 0x01,
  CPC_INPUT_DOWN_MASK = 0x02,
  CPC_INPUT_LEFT_MASK = 0x04,
  CPC_INPUT_RIGHT_MASK = 0x08,
  CPC_INPUT_BUTTON1_MASK = 0x10,
  CPC_INPUT_BUTTON2_MASK = 0x20,
  CPC_INPUT_START_MASK = 0x40
};

typedef enum cpc_sprite_encoding {
  CPC_SPRITE_ENCODING_MODE0 = 0,
  CPC_SPRITE_ENCODING_MODE1 = 1,
  CPC_SPRITE_ENCODING_MODE2 = 2
} cpc_sprite_encoding_t;

typedef struct cpc_sw_sprite_variant {
  const uint8_t* pixels;
  const uint8_t* masks;
  uint8_t width_bytes;
  uint8_t height_lines;
  uint8_t stride_bytes;
  uint8_t phase_count;
} cpc_sw_sprite_variant_t;

typedef struct cpc_sw_sprite_asset {
  const cpc_sw_sprite_variant_t* mode0;
  const cpc_sw_sprite_variant_t* mode1;
  const cpc_sw_sprite_variant_t* mode2;
} cpc_sw_sprite_asset_t;

typedef struct cpc_sw_sprite_x_resolution {
  uint8_t source_x_bytes;
  uint8_t phase;
} cpc_sw_sprite_x_resolution_t;

#define cpc_sprite_encoding_from_screen_mode(screen_mode_flags) ((cpc_sprite_encoding_t)((screen_mode_flags) & CPC_INIT_SCREEN_MODE_MASK))

#define cpc_sw_sprite_variant_for_encoding(asset, encoding) (((asset) == 0) ? 0 : ((encoding) == CPC_SPRITE_ENCODING_MODE1 ? (asset)->mode1 : ((encoding) == CPC_SPRITE_ENCODING_MODE2 ? (asset)->mode2 : (asset)->mode0)))

int cpc_init(cpc_profile_t profile, uint16_t flags);
void cpc_vblank_wait(void);

void cpc_input_poll(void);
cpc_input_state_t cpc_input_state(uint8_t player);
uint8_t cpc_input_up(uint8_t player);
uint8_t cpc_input_up_pressed(uint8_t player);
uint8_t cpc_input_down(uint8_t player);
uint8_t cpc_input_down_pressed(uint8_t player);
uint8_t cpc_input_left(uint8_t player);
uint8_t cpc_input_left_pressed(uint8_t player);
uint8_t cpc_input_right(uint8_t player);
uint8_t cpc_input_right_pressed(uint8_t player);
uint8_t cpc_input_button1(uint8_t player);
uint8_t cpc_input_button1_pressed(uint8_t player);
uint8_t cpc_input_button2(uint8_t player);
uint8_t cpc_input_button2_pressed(uint8_t player);
uint8_t cpc_input_start(uint8_t player);
uint8_t cpc_input_start_pressed(uint8_t player);

void cpc_sprite_show(uint8_t sprite_id, uint8_t visible);
void cpc_sprite_move(uint8_t sprite_id, uint16_t x, uint16_t y);
void cpc_sprite_pixels_set_id(uint8_t sprite_id, const uint8_t* pixels);
uint8_t cpc_sprite_collides(uint8_t sprite_a, uint8_t sprite_b, uint16_t tolerance);
void cpc_asic_unlock(void);
void cpc_asic_lock(void);
uint8_t cpc_sw_sprite_pixels_per_byte(cpc_sprite_encoding_t encoding);
uint8_t cpc_sw_sprite_resolve_x(const cpc_sw_sprite_asset_t* asset, cpc_sprite_encoding_t encoding, uint8_t source_x_pixels, cpc_sw_sprite_x_resolution_t* out_resolution);
uint8_t cpc_sw_sprite_draw_opaque_pixels_window(const cpc_sw_sprite_asset_t* asset, cpc_sprite_encoding_t encoding, uint8_t source_x_pixels, uint8_t source_y_lines, uint16_t screen_addr, uint8_t draw_width_bytes, uint8_t draw_height_lines);
uint8_t cpc_sw_sprite_draw_masked_pixels_window(const cpc_sw_sprite_asset_t* asset, cpc_sprite_encoding_t encoding, uint8_t source_x_pixels, uint8_t source_y_lines, uint16_t screen_addr, uint8_t draw_width_bytes, uint8_t draw_height_lines);
uint8_t cpc_sw_sprite_draw_opaque(const cpc_sw_sprite_asset_t* asset, cpc_sprite_encoding_t encoding, uint8_t phase, uint16_t screen_addr);
uint8_t cpc_sw_sprite_draw_masked(const cpc_sw_sprite_asset_t* asset, cpc_sprite_encoding_t encoding, uint8_t phase, uint16_t screen_addr);
uint8_t cpc_sw_sprite_draw_opaque_window(const cpc_sw_sprite_asset_t* asset, cpc_sprite_encoding_t encoding, uint8_t phase, uint16_t screen_addr, uint8_t source_x_bytes, uint8_t source_y_lines, uint8_t draw_width_bytes, uint8_t draw_height_lines);
uint8_t cpc_sw_sprite_draw_masked_window(const cpc_sw_sprite_asset_t* asset, cpc_sprite_encoding_t encoding, uint8_t phase, uint16_t screen_addr, uint8_t source_x_bytes, uint8_t source_y_lines, uint8_t draw_width_bytes, uint8_t draw_height_lines);
uint8_t cpc_sw_sprite_draw_opaque_clipped(const cpc_sw_sprite_asset_t* asset, cpc_sprite_encoding_t encoding, uint8_t phase, uint16_t screen_addr, uint8_t clip_width_bytes, uint8_t clip_height_lines);
uint8_t cpc_sw_sprite_draw_masked_clipped(const cpc_sw_sprite_asset_t* asset, cpc_sprite_encoding_t encoding, uint8_t phase, uint16_t screen_addr, uint8_t clip_width_bytes, uint8_t clip_height_lines);
void cpc_sw_sprite_draw_opaque_mode0(const uint8_t* pixels, uint8_t width_bytes, uint8_t height_lines, uint16_t screen_addr, uint8_t source_stride);
void cpc_sw_sprite_draw_masked_mode0(const uint8_t* pixels, const uint8_t* masks, uint8_t width_bytes, uint8_t height_lines, uint16_t screen_addr, uint8_t source_stride);

void cpc_sound_tone(uint8_t channel, uint16_t period, uint8_t volume);
void cpc_sound_silence(uint8_t channel);
void cpc_sound_set_tempo(uint8_t ticks_per_step);

/* Sound effect presets */
typedef enum cpc_sfx_preset {
  CPC_SFX_BEEP = 0,           /* Short high beep */
  CPC_SFX_BOOP = 1,           /* Low pitch boop */
  CPC_SFX_CHIRP = 2,          /* Rising pitch chirp */
  CPC_SFX_BUZZ = 3            /* Buzzy noise */
} cpc_sfx_preset_t;

void cpc_sound_play_sfx(cpc_sfx_preset_t preset, uint8_t channel);
void cpc_sound_play_sfx_custom(uint16_t period, uint8_t volume, uint8_t duration, uint8_t channel);

/* Text/font APIs */
void cpc_font_select(uint8_t font_id);
/* Installs a simple CPC+ raster program for a single screen pen.
  pen: CPC+ screen pen index (0..15).
  start_line: programmable raster line where the first colour is applied.
  colors: pointer to CPC+ xGRB colour words, one per scanline step.
  count: number of entries in colors.
  Each entry is applied on the next raster step below the previous one.
*/
void cpc_raster_set_program(uint8_t pen, uint8_t start_line, const uint16_t* colors, uint8_t count);
void cpc_raster_disable(void);
/* Installs a user handler to execute on a specific raster line.
   line: target scanline (0..223 for CPC+).
   handler: function pointer to code that runs during that line's interrupt.
   Handler should be fast; interrupt context means limited time per scanline.
   Up to 16 handlers can be active simultaneously.
*/
void cpc_raster_set_line_handler(uint8_t line, void (*handler)(void));
/* Removes the handler installed for a specific raster line.
   line: target scanline to clear.
*/
void cpc_raster_clear_line_handler(uint8_t line);
/* Returns the current raster line being displayed (0..223).
   Useful for frame-synchronous timing and raster effects coordination.
*/
uint8_t cpc_raster_get_current_line(void);
/* Sets a single screen pen (0..15) from a CPC firmware ink id (0..26). */
void cpc_pen_set(uint8_t pen, uint8_t ink);
void cpc_border_set(uint8_t ink);
void cpc_palette_set(const uint8_t* inks);
/* Writes 16 CPC+ xGRB palette words directly to screen pens 0..15. */
void cpc_palette_set_plus(const uint16_t* colors);
void cpc_screen_clear_mode0(uint8_t fill_byte);
/* Initializes tilemap state for a map of given dimensions.
   Allocates runtime state for tracking tilemap position and updates.
   width_tiles, height_tiles: dimensions of the complete tilemap.
*/
void cpc_tilemap_init(uint8_t width_tiles, uint8_t height_tiles);
/* Sets the tilemap data pointer for subsequent operations.
   tilemap_data: pointer to the tilemap index array (width × height bytes).
*/
void cpc_tilemap_set_data(const uint8_t* tilemap_data);
void cpc_tilemap_draw(const uint8_t* tiles, const uint8_t* tilemap, uint8_t map_width_tiles, uint8_t view_x_tiles, uint8_t view_y_tiles);
/* Reads a tile index from the tilemap at the given tile coordinates.
   Returns 0xFF if coordinates are out of bounds.
*/
uint8_t cpc_tilemap_get_tile(uint8_t x_tiles, uint8_t y_tiles);
/* Updates a single tile in the tilemap at the given coordinates.
   Useful for dynamic tile changes (breaking blocks, switches, etc).
*/
void cpc_tilemap_set_tile(uint8_t x_tiles, uint8_t y_tiles, uint8_t tile_id);
/* Draws the visible viewport portion of the tilemap with scrolling support.
   tiles: pointer to tile graphics table
   view_x_tiles, view_y_tiles: upper-left corner of viewport in tile coordinates
   Automatically clips to valid tilemap bounds.
*/
void cpc_tilemap_draw_viewport(const uint8_t* tiles, uint16_t view_x_tiles, uint16_t view_y_tiles);
/* Clears the entire tilemap, filling all cells with the given tile index.
   tile_id: the tile index to fill with (typically 0 for empty).
*/
void cpc_tilemap_clear(uint8_t tile_id);
/* Sets the coarse display-base offset written into CRTC R12/R13.
  Units are CPC display address characters, matching the hardware registers.
*/
void cpc_scroll_set_display_base(uint16_t crtc_offset_chars);
/* Sets CPC+ fine scroll phases and enables the hardware fine-scroll register.
  x_offset and y_offset are the low-nibble horizontal/vertical phases.
*/
void cpc_scroll_set_fine(uint8_t x_offset, uint8_t y_offset);
/* Disables CPC+ fine scroll while preserving the current coarse display base. */
void cpc_scroll_disable(void);
/* Compatibility helper: sets coarse display base and horizontal fine scroll.
  Equivalent to cpc_scroll_set_display_base(base) + cpc_scroll_set_fine(x, 0).
*/
void cpc_scroll_set(uint16_t crtc_offset_chars, uint8_t pixel_offset);
/* Writes one CPC CRTC register directly. Intended for low-level display geometry setup. */
void cpc_crtc_set_register(uint8_t reg, uint8_t value);
/* Sets the runtime default text foreground colour using a CPC firmware ink id. */
void cpc_text_set_ink(uint8_t ink);
/* Sets the runtime default text background colour using a CPC firmware ink id. */
void cpc_text_set_paper(uint8_t ink);
/* Positions the text cursor for incremental output with cpc_text_putc() or cpc_text_print(). */
void cpc_text_set_cursor(uint8_t col, uint8_t row);
/* Returns active font character width in pixels. */
uint8_t cpc_text_get_char_width(void);
/* Returns active font character height in pixels. */
uint8_t cpc_text_get_char_height(void);
/* Returns text row advance in scanlines used by the runtime renderer. */
uint8_t cpc_text_get_row_advance(void);
void cpc_text_clear(void);
/* Writes a single character at the current cursor position and advances the cursor. */
void cpc_text_putc(uint8_t ch);
/* Writes a null-terminated string starting at the current cursor position. */
void cpc_text_print(const char* text);
/* High-level text helper.
  col, row: character-cell coordinates in the text grid.
  text: null-terminated string to draw using the default runtime font settings.
*/
void cpc_text_print_at(uint8_t col, uint8_t row, const char* text);
/* Pixel-space text helper.
  x_px, y_px: pixel coordinates converted using active font metrics.
*/
void cpc_text_print_at_px(uint16_t x_px, uint16_t y_px, const char* text);
/* Low-level renderer for custom glyph tables or non-default font geometry.
  glyph_ptrs: 16-bit glyph pointer table, or 0 for the runtime default font.
  char_width: glyph width in pixels, or 0 for the runtime default.
  char_height: glyph height in pixels, or 0 for the runtime default.
  screen_addr: CPC screen base address, or 0 for the runtime default.
*/
void cpc_text_render_custom(const uint16_t* glyph_ptrs, uint8_t char_width, uint8_t char_height, uint16_t screen_addr);

/* Sound effect envelopes */
typedef struct cpc_sfx_envelope {
  uint8_t attack;             /* Attack time in vblanks */
  uint8_t peak_vol;           /* Peak volume (0..15) */
  uint8_t sustain_vol;        /* Sustain volume (0..15) */
  uint8_t release;            /* Release time in vblanks */
} cpc_sfx_envelope_t;

void cpc_sound_play_sfx_envelope(uint16_t period, const cpc_sfx_envelope_t* env, uint8_t channel);

/* Phase 1 music scaffold APIs */
void cpc_music_play(const uint16_t* periods, const uint8_t* volumes, uint8_t steps);
void cpc_music_stop(void);
void cpc_music_toggle(void);
void cpc_music_tick(void);

enum {
  CPC_RAM_BANK_0 = 0,
  CPC_RAM_BANK_1 = 1,
  CPC_RAM_BANK_2 = 2,
  CPC_RAM_BANK_3 = 3,
  CPC_RAM_BANK_4 = 4,
  CPC_RAM_BANK_5 = 5,
  CPC_RAM_BANK_6 = 6,
  CPC_RAM_BANK_7 = 7,
  CPC_RAM_BANK_8 = 8
};

void cpc_ram_bank_select(uint8_t bank_id);
void cpc_ram_bank_reset(void);

void cpc_bank_select(uint8_t bank_id);
void cpc_bank_disable(void);

#ifdef __cplusplus
}
#endif

#endif

#endif
