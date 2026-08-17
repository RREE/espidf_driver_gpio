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

with AUnit.Run;
with AUnit.Reporter.Text;

with Test_Suite;

procedure Main_AUnit is

   procedure Run is new AUnit.Run.Test_Runner (Test_Suite.Suite);

   Reporter : AUnit.Reporter.Text.Text_Reporter;

   use Ada.Text_IO;
begin
   New_Line;
   Put_Line ("espidf_driver_gpio -- AUnit test suite (ESPIDF.Driver.GPIO)");
   New_Line;

   Run (Reporter);

   New_Line;
   Put_Line ("AUnit run complete.");

   loop
      delay 60.0;
   end loop;
end Main_AUnit;
