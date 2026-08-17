--
--  Copyright (C) 2026, Rolf Ebert
--
--  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
--

with AUnit.Test_Caller;

with Test_ESPIDF_Driver_GPIO;

package body Test_Suite is

   package Caller is new AUnit.Test_Caller (Test_ESPIDF_Driver_GPIO.Test);

   -----------
   -- Suite --
   -----------

   function Suite return Access_Test_Suite is
      Result : constant Access_Test_Suite := New_Suite;
   begin
      Result.Add_Test
        (Caller.Create
           ("Initialize / defaults",
            Test_ESPIDF_Driver_GPIO.Test_Initialize_Defaults'Access));
      Result.Add_Test
        (Caller.Create
           ("Initialize / explicit",
            Test_ESPIDF_Driver_GPIO.Test_Initialize_Explicit'Access));
      Result.Add_Test
        (Caller.Create
           ("gpio_reset_pin",
            Test_ESPIDF_Driver_GPIO.Test_Reset_Pin'Access));
      Result.Add_Test
        (Caller.Create
           ("gpio_set_direction",
            Test_ESPIDF_Driver_GPIO.Test_Set_Direction'Access));
      Result.Add_Test
        (Caller.Create
           ("gpio_input_enable / output_enable / output_disable",
            Test_ESPIDF_Driver_GPIO.Test_Input_Output_Enable'Access));
      Result.Add_Test
        (Caller.Create
           ("gpio_config", Test_ESPIDF_Driver_GPIO.Test_Config'Access));
      Result.Add_Test
        (Caller.Create
           ("gpio_set_level / gpio_get_level",
            Test_ESPIDF_Driver_GPIO.Test_Set_Get_Level'Access));
      Result.Add_Test
        (Caller.Create
           ("gpio_set_pull_mode",
            Test_ESPIDF_Driver_GPIO.Test_Pull_Mode'Access));
      Result.Add_Test
        (Caller.Create
           ("gpio_pullup_en/dis, gpio_pulldown_en/dis",
            Test_ESPIDF_Driver_GPIO.Test_Pullup_Pulldown_Enable_Disable'Access));
      return Result;
   end Suite;

end Test_Suite;
