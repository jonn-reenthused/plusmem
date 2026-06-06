#include <stdint.h>

#include "../include/cpc_runtime.h"

typedef struct input_state {
  uint8_t up;
  uint8_t down;
  uint8_t left;
  uint8_t right;
  uint8_t button1;
  uint8_t button2;
  uint8_t start;
} input_state_t;

static input_state_t g_input[2];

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

void ceepcee_mock_backend_set_input_active_low(uint8_t player, uint8_t active_low_mask) {
  uint8_t raw_mask = 0;

  raw_mask |= (active_low_mask & CPC_INPUT_UP_MASK) ? 0 : CPC_INPUT_UP_MASK;
  raw_mask |= (active_low_mask & CPC_INPUT_DOWN_MASK) ? 0 : CPC_INPUT_DOWN_MASK;
  raw_mask |= (active_low_mask & CPC_INPUT_LEFT_MASK) ? 0 : CPC_INPUT_LEFT_MASK;
  raw_mask |= (active_low_mask & CPC_INPUT_RIGHT_MASK) ? 0 : CPC_INPUT_RIGHT_MASK;
  raw_mask |= (active_low_mask & CPC_INPUT_BUTTON1_MASK) ? 0 : CPC_INPUT_BUTTON1_MASK;
  raw_mask |= (active_low_mask & CPC_INPUT_BUTTON2_MASK) ? 0 : CPC_INPUT_BUTTON2_MASK;
  raw_mask |= (active_low_mask & CPC_INPUT_START_MASK) ? 0 : CPC_INPUT_START_MASK;

  ceepcee_mock_backend_set_input_raw(player, raw_mask);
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

void ceepcee_input_backend_reset(void) {
  for (uint8_t i = 0; i < 2; ++i) {
    g_input[i] = (input_state_t){0, 0, 0, 0, 0, 0, 0};
  }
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

uint8_t ceepcee_hw_input_raw(uint8_t player) {
  return ceepcee_mock_backend_input_raw(player);
}
