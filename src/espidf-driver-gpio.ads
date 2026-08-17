--
--  Copyright (C) 2026, Rolf Ebert
--
--  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
--

with Interfaces;

package ESPIDF.Driver.GPIO is

   type gpio_int_type_t is
     (GPIO_INTR_DISABLE,
      GPIO_INTR_POSEDGE,
      GPIO_INTR_NEGEDGE,
      GPIO_INTR_ANYEDGE,
      GPIO_INTR_LOW_LEVEL,
      GPIO_INTR_HIGH_LEVEL)
     with Convention => C;
   for gpio_int_type_t use
     (GPIO_INTR_DISABLE   => 0,
      GPIO_INTR_POSEDGE   => 1,
      GPIO_INTR_NEGEDGE   => 2,
      GPIO_INTR_ANYEDGE   => 3,
      GPIO_INTR_LOW_LEVEL  => 4,
      GPIO_INTR_HIGH_LEVEL => 5);

   type gpio_mode_t is
     (GPIO_MODE_DISABLE,
      GPIO_MODE_INPUT,
      GPIO_MODE_OUTPUT,
      GPIO_MODE_INPUT_OUTPUT,
      GPIO_MODE_OUTPUT_OD,
      GPIO_MODE_INPUT_OUTPUT_OD)
     with Convention => C;
   for gpio_mode_t use
     (GPIO_MODE_DISABLE         => 0,
      GPIO_MODE_INPUT           => 1,
      GPIO_MODE_OUTPUT          => 2,
      GPIO_MODE_INPUT_OUTPUT    => 3,
      GPIO_MODE_OUTPUT_OD       => 6,
      GPIO_MODE_INPUT_OUTPUT_OD => 7);

   type gpio_pullup_t is (GPIO_PULLUP_DISABLE, GPIO_PULLUP_ENABLE)
     with Convention => C;
   for gpio_pullup_t use
     (GPIO_PULLUP_DISABLE => 0, GPIO_PULLUP_ENABLE => 1);

   type gpio_pulldown_t is (GPIO_PULLDOWN_DISABLE, GPIO_PULLDOWN_ENABLE)
     with Convention => C;
   for gpio_pulldown_t use
     (GPIO_PULLDOWN_DISABLE => 0, GPIO_PULLDOWN_ENABLE => 1);

   type gpio_pull_mode_t is
     (GPIO_PULLUP_ONLY,
      GPIO_PULLDOWN_ONLY,
      GPIO_PULLUP_PULLDOWN,
      GPIO_FLOATING)
     with Convention => C;
   for gpio_pull_mode_t use
     (GPIO_PULLUP_ONLY     => 0,
      GPIO_PULLDOWN_ONLY   => 1,
      GPIO_PULLUP_PULLDOWN => 2,
      GPIO_FLOATING        => 3);

   type gpio_config_t is record
      Pin_Bit_Mask : Interfaces.Unsigned_64;
      Mode         : gpio_mode_t;
      Pull_Up_En   : gpio_pullup_t;
      Pull_Down_En : gpio_pulldown_t;
      Intr_Type    : gpio_int_type_t;
      --  Hys_Ctrl_Mode, v1 omits hys_ctrl_mode
   end record with Convention => C;

   procedure Initialize
     (Configuration : out gpio_config_t;
      Pin_Bit_Mask  : Interfaces.Unsigned_64;
      Mode          : gpio_mode_t;
      Pull_Up_En    : gpio_pullup_t   := GPIO_PULLUP_DISABLE;
      Pull_Down_En  : gpio_pulldown_t := GPIO_PULLDOWN_DISABLE;
      Intr_Type     : gpio_int_type_t := GPIO_INTR_DISABLE);

   function gpio_config
     (pGPIOConfig : in out gpio_config_t) return esp_err_t
      with Import, Convention => C, Link_Name => "gpio_config";
   --  Sets IE/OE from Mode; GPIO_MODE_OUTPUT alone disables input readback.

   --  Direct pin control

   function gpio_reset_pin
     (gpio_num : gpio_num_t) return esp_err_t
      with Import, Convention => C, Link_Name => "gpio_reset_pin";

   function gpio_set_direction
     (gpio_num : gpio_num_t;
      mode     : gpio_mode_t) return esp_err_t
      with Import, Convention => C, Link_Name => "gpio_set_direction";
   --  Also resets IE/OE from mode, undoing a prior gpio_input_enable.

   function gpio_input_enable
     (gpio_num : gpio_num_t) return esp_err_t
      with Import, Convention => C, Link_Name => "gpio_input_enable";
   --  Call after an output-only mode so gpio_get_level can read the pin.

   function gpio_output_enable
     (gpio_num : gpio_num_t) return esp_err_t
      with Import, Convention => C, Link_Name => "gpio_output_enable";

   function gpio_output_disable
     (gpio_num : gpio_num_t) return esp_err_t
      with Import, Convention => C, Link_Name => "gpio_output_disable";

   function gpio_set_level
     (gpio_num : gpio_num_t;
      level    : uint32_t) return esp_err_t
      with Import, Convention => C, Link_Name => "gpio_set_level";

   function gpio_get_level
     (gpio_num : gpio_num_t) return int
      with Import, Convention => C, Link_Name => "gpio_get_level";
   --  Raw level (0/1), not esp_err_t; needs input enabled to read back.

   function gpio_set_pull_mode
     (gpio_num : gpio_num_t;
      pull     : gpio_pull_mode_t) return esp_err_t
      with Import, Convention => C, Link_Name => "gpio_set_pull_mode";
   --  No getter counterpart; read pull state via gpio_get_io_config.

   function gpio_pullup_en
     (gpio_num : gpio_num_t) return esp_err_t
      with Import, Convention => C, Link_Name => "gpio_pullup_en";

   function gpio_pullup_dis
     (gpio_num : gpio_num_t) return esp_err_t
      with Import, Convention => C, Link_Name => "gpio_pullup_dis";

   function gpio_pulldown_en
     (gpio_num : gpio_num_t) return esp_err_t
      with Import, Convention => C, Link_Name => "gpio_pulldown_en";

   function gpio_pulldown_dis
     (gpio_num : gpio_num_t) return esp_err_t
      with Import, Convention => C, Link_Name => "gpio_pulldown_dis";

   --  IO configuration readback

   type gpio_drive_cap_t is
     (GPIO_DRIVE_CAP_0,
      GPIO_DRIVE_CAP_1,
      GPIO_DRIVE_CAP_2,
      GPIO_DRIVE_CAP_3)
     with Convention => C;
   for gpio_drive_cap_t use
     (GPIO_DRIVE_CAP_0 => 0,
      GPIO_DRIVE_CAP_1 => 1,
      GPIO_DRIVE_CAP_2 => 2,
      GPIO_DRIVE_CAP_3 => 3);
   --  C's GPIO_DRIVE_CAP_DEFAULT (= 2, an alias of GPIO_DRIVE_CAP_2) and
   --  GPIO_DRIVE_CAP_MAX (a range sentinel, not a real value) are omitted:
   --  Ada enumeration representation clauses require distinct values.

   type gpio_io_config_t is record
      Fun_Sel           : uint32_t;
      Sig_Out           : uint32_t;
      Drv               : gpio_drive_cap_t;
      Pu                : bool;
      Pd                : bool;
      Ie                : bool;
      Oe                : bool;
      Oe_Ctrl_By_Periph : bool;
      Oe_Inv            : bool;
      Od                : bool;
      Slp_Sel           : bool;
   end record with Convention => C;

   function gpio_get_io_config
     (gpio_num      : gpio_num_t;
      out_io_config : out gpio_io_config_t) return esp_err_t
      with Import, Convention => C, Link_Name => "gpio_get_io_config";
   --  The only true register-level readback in this API; rest is write-only.

end ESPIDF.Driver.GPIO;
