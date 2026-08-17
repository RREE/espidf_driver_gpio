--
--  Copyright (C) 2026, Rolf Ebert
--
--  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
--

with Interfaces;          use Interfaces;
with Interfaces.C;        use Interfaces.C;
with AUnit.Assertions;    use AUnit.Assertions;

with ESPIDF;              use ESPIDF;
with ESPIDF.Driver;       use ESPIDF.Driver;
with ESPIDF.Driver.GPIO;  use ESPIDF.Driver.GPIO;

package body Test_ESPIDF_Driver_GPIO is

   Test_Pin : constant gpio_num_t := 22;
   --  One of only three GPIOs the CYD leaves unwired on its header
   --  (22, 27, 35). GPIO 35 is input-only. GPIO 27 is reported
   --  unreliable/mislabeled
   --  https://www.espboards.dev/esp32/cyd-esp32-2432s028/
   --  https://randomnerdtutorials.com/esp32-cheap-yellow-display-cyd-pinout-esp32-2432s028r/

   Test_Pin_Mask : constant Unsigned_64 :=
     Shift_Left (Unsigned_64'(1), Natural (Test_Pin));

   ------------
   -- Set_Up --
   ------------

   overriding procedure Set_Up (T : in out Test) is
      Config : gpio_config_t;
   begin
      Assert (gpio_reset_pin (Test_Pin) = ESP_OK, "gpio_reset_pin failed");
      Initialize
        (Config, Pin_Bit_Mask => Test_Pin_Mask, Mode => GPIO_MODE_OUTPUT);
      Assert (gpio_config (Config) = ESP_OK, "gpio_config failed in Set_Up");

      --  GPIO_MODE_OUTPUT alone does not enable the pin's input buffer, so
      --  gpio_get_level can't see the driven level without this -- tests
      --  that round-trip via gpio_set_level/gpio_get_level need it.
      Assert
        (gpio_input_enable (Test_Pin) = ESP_OK,
         "gpio_input_enable failed in Set_Up");
   end Set_Up;

   ---------------
   -- Tear_Down --
   ---------------

   overriding procedure Tear_Down (T : in out Test) is
      Ignore : esp_err_t;
      pragma Unreferenced (Ignore);
   begin
      Ignore := gpio_set_pull_mode (Test_Pin, GPIO_FLOATING);
      --  Leave no active pull behind for the next test / user.
   end Tear_Down;

   ------------------------------
   -- Test_Initialize_Defaults --
   ------------------------------

   procedure Test_Initialize_Defaults (T : in out Test) is
      Config : gpio_config_t;
   begin
      Initialize
        (Config, Pin_Bit_Mask => Test_Pin_Mask, Mode => GPIO_MODE_OUTPUT);
      Assert
        (Config.Pin_Bit_Mask = Test_Pin_Mask,
         "Pin_Bit_Mask not carried through");
      Assert (Config.Mode = GPIO_MODE_OUTPUT, "Mode not carried through");
      Assert
        (Config.Pull_Up_En = GPIO_PULLUP_DISABLE, "Pull_Up_En default wrong");
      Assert
        (Config.Pull_Down_En = GPIO_PULLDOWN_DISABLE,
         "Pull_Down_En default wrong");
      Assert
        (Config.Intr_Type = GPIO_INTR_DISABLE, "Intr_Type default wrong");
   end Test_Initialize_Defaults;

   ------------------------------
   -- Test_Initialize_Explicit --
   ------------------------------

   procedure Test_Initialize_Explicit (T : in out Test) is
      Config : gpio_config_t;
   begin
      Initialize
        (Config,
         Pin_Bit_Mask => Test_Pin_Mask,
         Mode         => GPIO_MODE_INPUT_OUTPUT,
         Pull_Up_En   => GPIO_PULLUP_ENABLE,
         Pull_Down_En => GPIO_PULLDOWN_ENABLE,
         Intr_Type    => GPIO_INTR_ANYEDGE);
      Assert
        (Config.Mode = GPIO_MODE_INPUT_OUTPUT, "Mode not carried through");
      Assert
        (Config.Pull_Up_En = GPIO_PULLUP_ENABLE,
         "Pull_Up_En not carried through");
      Assert
        (Config.Pull_Down_En = GPIO_PULLDOWN_ENABLE,
         "Pull_Down_En not carried through");
      Assert
        (Config.Intr_Type = GPIO_INTR_ANYEDGE,
         "Intr_Type not carried through");
   end Test_Initialize_Explicit;

   --------------------
   -- Test_Reset_Pin --
   --------------------

   procedure Test_Reset_Pin (T : in out Test) is
   begin
      Assert (gpio_reset_pin (Test_Pin) = ESP_OK, "gpio_reset_pin failed");
   end Test_Reset_Pin;

   ------------------------
   -- Test_Set_Direction --
   ------------------------

   procedure Test_Set_Direction (T : in out Test) is
   begin
      Assert
        (gpio_set_direction (Test_Pin, GPIO_MODE_OUTPUT) = ESP_OK,
         "gpio_set_direction failed");

      --  GPIO_MODE_OUTPUT has no "input" bit, so gpio_set_direction just
      --  disabled the input path Set_Up had enabled -- re-enable it so
      --  gpio_get_level below can actually see the driven level.
      Assert
        (gpio_input_enable (Test_Pin) = ESP_OK, "gpio_input_enable failed");

      --  Confirm OUTPUT direction is actually functional, not just
      --  accepted, via a level round-trip.
      Assert
        (gpio_set_level (Test_Pin, 1) = ESP_OK, "gpio_set_level (1) failed");
      Assert
        (gpio_get_level (Test_Pin) = 1,
         "gpio_get_level did not read back 1 after gpio_set_direction");

      Assert
        (gpio_set_level (Test_Pin, 0) = ESP_OK, "gpio_set_level (0) failed");
      Assert
        (gpio_get_level (Test_Pin) = 0,
         "gpio_get_level did not read back 0 after gpio_set_direction");
   end Test_Set_Direction;

   ------------------------------
   -- Test_Input_Output_Enable --
   ------------------------------

   procedure Test_Input_Output_Enable (T : in out Test) is
   begin
      Assert
        (gpio_output_enable (Test_Pin) = ESP_OK, "gpio_output_enable failed");
      Assert
        (gpio_input_enable (Test_Pin) = ESP_OK, "gpio_input_enable failed");

      --  With output enabled, a driven level must actually reach the pad.
      Assert
        (gpio_set_level (Test_Pin, 1) = ESP_OK, "gpio_set_level (1) failed");
      Assert
        (gpio_get_level (Test_Pin) = 1,
         "gpio_get_level did not read back 1 while output enabled");

      Assert
        (gpio_output_disable (Test_Pin) = ESP_OK,
         "gpio_output_disable failed");

      --  With output disabled, the pad floats and is governed by the pull
      --  resistor, not by gpio_set_level -- pin it low via GPIO_PULLDOWN_ONLY
      --  so a level that still reached the pad (i.e. output_disable didn't
      --  really disable the driver) would be caught.
      Assert
        (gpio_set_pull_mode (Test_Pin, GPIO_PULLDOWN_ONLY) = ESP_OK,
         "gpio_set_pull_mode (GPIO_PULLDOWN_ONLY) failed");
      Assert
        (gpio_set_level (Test_Pin, 1) = ESP_OK,
         "gpio_set_level (1) failed (register write, not electrical)");
      Assert
        (gpio_get_level (Test_Pin) = 0,
         "gpio_get_level read the latched output level while output"
         & " disabled -- gpio_output_disable did not actually disable"
         & " the driver");
      Assert
        (gpio_set_pull_mode (Test_Pin, GPIO_FLOATING) = ESP_OK,
         "gpio_set_pull_mode (GPIO_FLOATING) failed");

      Assert
        (gpio_output_enable (Test_Pin) = ESP_OK,
         "gpio_output_enable (restore) failed");
   end Test_Input_Output_Enable;

   -----------------
   -- Test_Config --
   -----------------

   procedure Test_Config (T : in out Test) is
      Config : gpio_config_t;
   begin
      Initialize
        (Config, Pin_Bit_Mask => Test_Pin_Mask, Mode => GPIO_MODE_OUTPUT);
      Assert (gpio_config (Config) = ESP_OK, "gpio_config failed");

      --  Mode => GPIO_MODE_OUTPUT has no "input" bit, so gpio_config just
      --  disabled the input path Set_Up had enabled -- re-enable it so
      --  gpio_get_level below can actually see the driven level.
      Assert
        (gpio_input_enable (Test_Pin) = ESP_OK, "gpio_input_enable failed");

      --  Confirm the configured OUTPUT mode is actually functional, not
      --  just accepted, via a level round-trip.
      Assert
        (gpio_set_level (Test_Pin, 1) = ESP_OK, "gpio_set_level (1) failed");
      Assert
        (gpio_get_level (Test_Pin) = 1,
         "gpio_get_level did not read back 1 after gpio_config");

      Assert
        (gpio_set_level (Test_Pin, 0) = ESP_OK, "gpio_set_level (0) failed");
      Assert
        (gpio_get_level (Test_Pin) = 0,
         "gpio_get_level did not read back 0 after gpio_config");
   end Test_Config;

   --------------------------
   -- Test_Set_Get_Level --
   --------------------------

   procedure Test_Set_Get_Level (T : in out Test) is
   begin
      Assert
        (gpio_set_level (Test_Pin, 1) = ESP_OK, "gpio_set_level (1) failed");
      Assert
        (gpio_get_level (Test_Pin) = 1,
         "gpio_get_level did not read back 1");

      Assert
        (gpio_set_level (Test_Pin, 0) = ESP_OK, "gpio_set_level (0) failed");
      Assert
        (gpio_get_level (Test_Pin) = 0,
         "gpio_get_level did not read back 0");
   end Test_Set_Get_Level;

   --------------------
   -- Test_Pull_Mode --
   --------------------

   procedure Test_Pull_Mode (T : in out Test) is
      Config : gpio_io_config_t;
   begin
      Assert
        (gpio_set_pull_mode (Test_Pin, GPIO_PULLUP_ONLY) = ESP_OK,
         "gpio_set_pull_mode (GPIO_PULLUP_ONLY) failed");
      Assert
        (gpio_get_io_config (Test_Pin, Config) = ESP_OK,
         "gpio_get_io_config failed after GPIO_PULLUP_ONLY");
      Assert (Boolean (Config.Pu), "Pu not set after GPIO_PULLUP_ONLY");
      Assert
        (not Boolean (Config.Pd), "Pd unexpectedly set after GPIO_PULLUP_ONLY");

      Assert
        (gpio_set_pull_mode (Test_Pin, GPIO_PULLDOWN_ONLY) = ESP_OK,
         "gpio_set_pull_mode (GPIO_PULLDOWN_ONLY) failed");
      Assert
        (gpio_get_io_config (Test_Pin, Config) = ESP_OK,
         "gpio_get_io_config failed after GPIO_PULLDOWN_ONLY");
      Assert
        (not Boolean (Config.Pu),
         "Pu unexpectedly set after GPIO_PULLDOWN_ONLY");
      Assert (Boolean (Config.Pd), "Pd not set after GPIO_PULLDOWN_ONLY");

      Assert
        (gpio_set_pull_mode (Test_Pin, GPIO_FLOATING) = ESP_OK,
         "gpio_set_pull_mode (GPIO_FLOATING) failed");
      Assert
        (gpio_get_io_config (Test_Pin, Config) = ESP_OK,
         "gpio_get_io_config failed after GPIO_FLOATING");
      Assert
        (not Boolean (Config.Pu), "Pu unexpectedly set after GPIO_FLOATING");
      Assert
        (not Boolean (Config.Pd), "Pd unexpectedly set after GPIO_FLOATING");
   end Test_Pull_Mode;

   -----------------------------------------
   -- Test_Pullup_Pulldown_Enable_Disable --
   -----------------------------------------

   procedure Test_Pullup_Pulldown_Enable_Disable (T : in out Test) is
      Config : gpio_io_config_t;
   begin
      Assert (gpio_pullup_en (Test_Pin) = ESP_OK, "gpio_pullup_en failed");
      Assert
        (gpio_get_io_config (Test_Pin, Config) = ESP_OK,
         "gpio_get_io_config failed after gpio_pullup_en");
      Assert (Boolean (Config.Pu), "Pu not set after gpio_pullup_en");

      Assert (gpio_pullup_dis (Test_Pin) = ESP_OK, "gpio_pullup_dis failed");
      Assert
        (gpio_get_io_config (Test_Pin, Config) = ESP_OK,
         "gpio_get_io_config failed after gpio_pullup_dis");
      Assert (not Boolean (Config.Pu), "Pu still set after gpio_pullup_dis");

      Assert
        (gpio_pulldown_en (Test_Pin) = ESP_OK, "gpio_pulldown_en failed");
      Assert
        (gpio_get_io_config (Test_Pin, Config) = ESP_OK,
         "gpio_get_io_config failed after gpio_pulldown_en");
      Assert (Boolean (Config.Pd), "Pd not set after gpio_pulldown_en");

      Assert
        (gpio_pulldown_dis (Test_Pin) = ESP_OK, "gpio_pulldown_dis failed");
      Assert
        (gpio_get_io_config (Test_Pin, Config) = ESP_OK,
         "gpio_get_io_config failed after gpio_pulldown_dis");
      Assert
        (not Boolean (Config.Pd), "Pd still set after gpio_pulldown_dis");
   end Test_Pullup_Pulldown_Enable_Disable;

end Test_ESPIDF_Driver_GPIO;
