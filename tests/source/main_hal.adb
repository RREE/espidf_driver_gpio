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

with HAL.GPIO;

with ESPIDF.HAL.GPIO;

procedure Main_HAL is

   Red   : ESPIDF.HAL.GPIO.GPIO_Point (Pin => 4);
   Green : ESPIDF.HAL.GPIO.GPIO_Point (Pin => 16);
   Blue  : ESPIDF.HAL.GPIO.GPIO_Point (Pin => 17);
   --  CYD onboard RGB LED, active-low. Exercises ESPIDF.HAL.GPIO, the
   --  HAL.GPIO adapter, rather than ESPIDF.Driver.GPIO directly.

   procedure Set (Point : in out ESPIDF.HAL.GPIO.GPIO_Point; On : Boolean) is
   begin
      --  Active-low: Clear (drive low) turns the LED on.
      if On then
         Point.Clear;
      else
         Point.Set;
      end if;
   end Set;

   use Ada.Text_IO;
begin
   New_Line;
   Put_Line ("espidf_driver_gpio -- RGB LED validation (HAL.GPIO)");
   New_Line;

   Red.Set_Mode (HAL.GPIO.Output);
   Green.Set_Mode (HAL.GPIO.Output);
   Blue.Set_Mode (HAL.GPIO.Output);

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
end Main_HAL;
