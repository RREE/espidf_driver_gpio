/*
 *  Copyright (C) 2026, Rolf Ebert
 *
 *  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
 */

#include "driver/gpio.h"

int __ada_sizeof_gpio_config_t = sizeof (gpio_config_t);

void __ada_gpio_config_t__initialize
   (gpio_config_t* Configuration,
    uint64_t pin_bit_mask,
    gpio_mode_t mode,
    gpio_pullup_t pull_up_en,
    gpio_pulldown_t pull_down_en,
    gpio_int_type_t intr_type)
{
    Configuration->pin_bit_mask = pin_bit_mask;
    Configuration->mode = mode;
    Configuration->pull_up_en = pull_up_en;
    Configuration->pull_down_en = pull_down_en;
    Configuration->intr_type = intr_type;
}
