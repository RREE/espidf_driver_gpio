--
--  Copyright (C) 2026, Rolf Ebert
--
--  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
--

package body ESPIDF.Driver.GPIO is

   ----------------
   -- Initialize --
   ----------------

   procedure Initialize
     (Configuration : out gpio_config_t;
      Pin_Bit_Mask  : Interfaces.Unsigned_64;
      Mode          : gpio_mode_t;
      Pull_Up_En    : gpio_pullup_t   := GPIO_PULLUP_DISABLE;
      Pull_Down_En  : gpio_pulldown_t := GPIO_PULLDOWN_DISABLE;
      Intr_Type     : gpio_int_type_t := GPIO_INTR_DISABLE)
   is
   begin
      Configuration := (Pin_Bit_Mask => Pin_Bit_Mask,
                        Mode         => Mode,
                        Pull_Up_En   => Pull_Up_En,
                        Pull_Down_En => Pull_Down_En,
                        Intr_Type    => Intr_Type);
   end Initialize;

end ESPIDF.Driver.GPIO;
