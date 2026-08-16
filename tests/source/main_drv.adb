--
--  Copyright (C) 2026, Rolf Ebert
--
--  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
--

pragma Warnings (Off, "is an internal GNAT unit");
with System.Tasking.Initialization;
pragma Elaborate_All (System.Tasking.Initialization);
pragma Warnings (On, "is an internal GNAT unit");
--  `System.Tasking.Initialization` should be with-ed to setup task-safe
--  soft links, which is required due to use of FreeRTOS by ESP-IDF.

with Ada.Text_IO;
with Interfaces;

with ESPIDF;               use ESPIDF;
with ESPIDF.Driver;        use ESPIDF.Driver;
with ESPIDF.Driver.GPIO;   use ESPIDF.Driver.GPIO;

procedure Main_Drv is

   Red   : constant gpio_num_t := 4;
   Green : constant gpio_num_t := 16;
   Blue  : constant gpio_num_t := 17;
   --  CYD onboard RGB LED, active-low.

   procedure Check (What : String; Result : esp_err_t) is
   begin
      if Result /= ESP_OK then
         Ada.Text_IO.Put_Line
           (What & " failed, esp_err_t =" & esp_err_t'Image (Result));
      end if;
   end Check;

   procedure Configure_Output (Pin : gpio_num_t)
   is
      Config : gpio_config_t;
      use Interfaces;
   begin
      Check ("gpio_reset_pin", gpio_reset_pin (Pin));

      Initialize (Configuration => Config,
                  pin_bit_mask  => Shift_Left (Unsigned_64'(1), Natural (Pin)),
                  mode          => GPIO_MODE_OUTPUT);

      Check ("gpio_config", gpio_config (Config));
   end Configure_Output;

   procedure Set (Pin : gpio_num_t; On : Boolean)
   is
      --  Active-low: level 0 turns the LED on, level 1 turns it off.
      Level : constant uint32_t := (if On then 0 else 1);
   begin
      Check ("gpio_set_level", gpio_set_level (Pin, Level));
   end Set;

   use Ada.Text_IO;
begin
   New_Line;
   Put_Line ("espidf_driver_gpio -- RGB LED validation");
   New_Line;

   Configure_Output (Red);
   Configure_Output (Green);
   Configure_Output (Blue);

   loop
      Put_Line ("Red");
      Set (Red, True);
      Set (Green, False);
      Set (Blue, False);
      delay 1.0;

      Put_Line ("Green");
      Set (Red, False);
      Set (Green, True);
      Set (Blue, False);
      delay 1.0;

      Put_Line ("Blue");
      Set (Red, False);
      Set (Green, False);
      Set (Blue, True);
      delay 1.0;

      Put_Line ("Off");
      Set (Red, False);
      Set (Green, False);
      Set (Blue, False);
      delay 1.0;
   end loop;
end Main_Drv;
