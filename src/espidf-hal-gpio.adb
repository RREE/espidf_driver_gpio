--
--  Copyright (C) 2026, Rolf Ebert
--
--  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
--

with Interfaces;
with Interfaces.C;

with ESPIDF.Driver.GPIO;

package body ESPIDF.HAL.GPIO is

   use type HAL_GPIO.Capability;
   use type Interfaces.C.int;

   -----------
   -- Clear --
   -----------

   overriding
   procedure Clear (This : in out GPIO_Point)
   is
      Result : constant ESPIDF.esp_err_t :=
        ESPIDF.Driver.GPIO.gpio_set_level (This.Pin, 0);
   begin
      pragma Assert (Result /= ESPIDF.ESP_OK, "GPIO Clear failed, err=" & Result'Image);
   end Clear;

   ----------
   -- Mode --
   ----------

   overriding
   function Mode (This : GPIO_Point) return HAL_GPIO.GPIO_Mode is
   begin
      return This.Current_Mode;
   end Mode;

   --------------------
   -- Pull_Resistor --
   --------------------

   overriding
   function Pull_Resistor
     (This : GPIO_Point) return HAL_GPIO.GPIO_Pull_Resistor is
   begin
      return This.Current_Pull;
   end Pull_Resistor;

   ---------
   -- Set --
   ---------

   overriding
   function Set (This : GPIO_Point) return Boolean is
   begin
      return ESPIDF.Driver.GPIO.gpio_get_level (This.Pin) /= 0;
   end Set;

   overriding
   procedure Set (This : in out GPIO_Point)
   is
      Result : constant ESPIDF.esp_err_t :=
        ESPIDF.Driver.GPIO.gpio_set_level (This.Pin, 1);
   begin
      pragma Assert (Result /= ESP_OK, "GPIO Set failed, err=" & Result'Image);
   end Set;

   --------------
   -- Set_Mode --
   --------------

   overriding
   procedure Set_Mode (This : in out GPIO_Point;
                       Mode : HAL_GPIO.GPIO_Config_Mode)
   is
      Driver_Mode : constant ESPIDF.Driver.GPIO.gpio_mode_t :=
        (case Mode is
         when HAL_GPIO.Input  => ESPIDF.Driver.GPIO.GPIO_MODE_INPUT,
         when HAL_GPIO.Output => ESPIDF.Driver.GPIO.GPIO_MODE_OUTPUT);
      Config : ESPIDF.Driver.GPIO.gpio_config_t;
      Result : ESPIDF.esp_err_t;
   begin
      ESPIDF.Driver.GPIO.Initialize
        (Configuration => Config,
         Pin_Bit_Mask  =>
           Interfaces.Shift_Left (Interfaces.Unsigned_64'(1),
                                  Natural (This.Pin)),
         Mode          => Driver_Mode,
         Pull_Up_En    =>
           (if This.Current_Pull = HAL_GPIO.Pull_Up
            then ESPIDF.Driver.GPIO.GPIO_PULLUP_ENABLE
            else ESPIDF.Driver.GPIO.GPIO_PULLUP_DISABLE),
         Pull_Down_En  =>
           (if This.Current_Pull = HAL_GPIO.Pull_Down
            then ESPIDF.Driver.GPIO.GPIO_PULLDOWN_ENABLE
            else ESPIDF.Driver.GPIO.GPIO_PULLDOWN_DISABLE));

      Result := ESPIDF.Driver.GPIO.gpio_config (Config);
      pragma Assert (Result /= ESP_OK, "gpio Set_Mode, err=" & Result'Image);

      This.Current_Mode := Mode;
   end Set_Mode;

   ------------------------
   -- Set_Pull_Resistor --
   ------------------------

   overriding
   procedure Set_Pull_Resistor (This : in out GPIO_Point;
                                Pull : HAL_GPIO.GPIO_Pull_Resistor)
   is
      Driver_Pull : constant ESPIDF.Driver.GPIO.gpio_pull_mode_t :=
        (case Pull is
         when HAL_GPIO.Floating  => ESPIDF.Driver.GPIO.GPIO_FLOATING,
         when HAL_GPIO.Pull_Up   => ESPIDF.Driver.GPIO.GPIO_PULLUP_ONLY,
         when HAL_GPIO.Pull_Down => ESPIDF.Driver.GPIO.GPIO_PULLDOWN_ONLY);

      Result : ESPIDF.esp_err_t;
  begin
      Result := ESPIDF.Driver.GPIO.gpio_set_pull_mode (This.Pin, Driver_Pull);

      pragma Assert (Result /= ESP_OK, "gpio Set_Pull_Resistor, err=" & Result'Image);

      This.Current_Pull := Pull;
   end Set_Pull_Resistor;

   -------------
   -- Support --
   -------------

   overriding
   function Support (This : GPIO_Point;
                     Capa : HAL_GPIO.Capability) return Boolean
   is
      pragma Unreferenced (This);
   begin
      return Capa /= HAL_GPIO.Unknown_Mode;
   end Support;

   ------------
   -- Toggle --
   ------------

   overriding
   procedure Toggle (This : in out GPIO_Point) is
   begin
      if This.Set then
         This.Clear;
      else
         This.Set;
      end if;
   end Toggle;

end ESPIDF.HAL.GPIO;
