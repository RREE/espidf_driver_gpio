--
--  Copyright (C) 2026, Rolf Ebert
--
--  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
--

with AUnit.Test_Fixtures;

package Test_ESPIDF_Driver_GPIO is

   type Test is new AUnit.Test_Fixtures.Test_Fixture with null record;

   overriding procedure Set_Up (T : in out Test);
   overriding procedure Tear_Down (T : in out Test);

   procedure Test_Initialize_Defaults (T : in out Test);
   procedure Test_Initialize_Explicit (T : in out Test);
   procedure Test_Reset_Pin (T : in out Test);
   procedure Test_Set_Direction (T : in out Test);
   procedure Test_Input_Output_Enable (T : in out Test);
   procedure Test_Config (T : in out Test);
   procedure Test_Set_Get_Level (T : in out Test);
   procedure Test_Pull_Mode (T : in out Test);
   procedure Test_Pullup_Pulldown_Enable_Disable (T : in out Test);

end Test_ESPIDF_Driver_GPIO;
