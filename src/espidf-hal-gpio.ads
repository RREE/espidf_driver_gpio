--
--  Copyright (C) 2026, Rolf Ebert
--
--  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
--

with HAL.GPIO;

with ESPIDF.Driver;

package ESPIDF.HAL.GPIO is

   package HAL_GPIO renames Standard.HAL.GPIO;

   GPIO_Error : exception;
   --  Raised when an underlying ESP-IDF driver/gpio.h call reports an
   --  error (esp_err_t /= ESP_OK). The exception message carries the
   --  failing function name and the esp_err_t value.

   type GPIO_Point
     (Pin : ESPIDF.Driver.gpio_num_t) is
     new HAL_GPIO.GPIO_Point with private;
   --  Adapts a single ESP-IDF GPIO pin to the standard HAL.GPIO
   --  interface. ESP-IDF's driver/gpio.h API is call-based (no
   --  memory-mapped registers exposed to this binding), so this type
   --  caches the mode and pull-resistor configuration last requested
   --  through Set_Mode / Set_Pull_Resistor rather than reading it back
   --  from hardware.

   overriding
   function Support (This : GPIO_Point;
                     Capa : HAL_GPIO.Capability) return Boolean;

   overriding
   function Mode (This : GPIO_Point) return HAL_GPIO.GPIO_Mode;

   overriding
   procedure Set_Mode (This : in out GPIO_Point;
                       Mode : HAL_GPIO.GPIO_Config_Mode);

   overriding
   function Pull_Resistor
     (This : GPIO_Point) return HAL_GPIO.GPIO_Pull_Resistor;

   overriding
   procedure Set_Pull_Resistor
     (This : in out GPIO_Point;
      Pull : HAL_GPIO.GPIO_Pull_Resistor);

   overriding
   function Set (This : GPIO_Point) return Boolean;
   --  Reads the level of the pin.

   overriding
   procedure Set (This : in out GPIO_Point);
   --  Drives the pin high

   overriding
   procedure Clear (This : in out GPIO_Point);
   --  Drives the pin low

   overriding
   procedure Toggle (This : in out GPIO_Point);

private

   type GPIO_Point (Pin : ESPIDF.Driver.gpio_num_t) is
      new HAL_GPIO.GPIO_Point with record
      Current_Mode : HAL_GPIO.GPIO_Mode := HAL_GPIO.Unknown_Mode;
      Current_Pull : HAL_GPIO.GPIO_Pull_Resistor := HAL_GPIO.Floating;
   end record;

end ESPIDF.HAL.GPIO;
