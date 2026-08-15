# espidf_driver_gpio — Design & Implementation Plan

Ada bindings for ESP-IDF's GPIO driver (`driver/gpio.h`), following the
same conventions established by `godunko/espidf_driver_i2c` and
worked out for `espidf_driver_spi` (see that repo's
`doc/implementation_plan.md` for the fuller rationale behind each
convention below).

## Why this crate exists

`ESPIDF.Driver.gpio_num_t` already lives in the root `espidf` crate,
carrying a `-- XXX Move to GPIO driver` TODO from the author — a pin
*number* type, but no actual pin *control* (set/read/configure) anywhere
yet. Two concrete needs make this the next crate to build, ahead of
anything display-specific:

1. `espidf_driver_spi`'s deferred manual-CS mode (peripheral drivers that
   toggle chip-select themselves via raw GPIO).
2. Driving the CYD's ILI9341 at all needs a DC (data/command) pin and
   likely a RESET pin toggled around SPI transfers — not part of the SPI
   transaction in ESP-IDF's model, entirely the application/driver code's
   job.

**Scope decision**: keep using the existing `ESPIDF.Driver.gpio_num_t`
for pin-number *parameters* (matching what `espidf_driver_i2c`/
`espidf_driver_spi` already do) rather than defining a competing type in
this crate. This crate is purely additive — it adds the manipulation
functions that operate on that already-shared type. Moving `gpio_num_t`
itself out of the root `espidf` crate (per the author's TODO) is his call
to make upstream, not something this crate should force by introducing a
second type.

## Conventions (matching `espidf_driver_i2c`/`espidf_driver_spi`)

- Package: `ESPIDF.Driver.GPIO`.
- Every function returns `ESPIDF.esp_err_t` directly — **except**
  `gpio_get_level`, which ESP-IDF itself defines as returning a plain
  `int` (0/1), not `esp_err_t`. Keep that deviation as-is rather than
  papering over it with a fabricated error path.
- Functions keep their literal C names (`gpio_set_level`,
  `gpio_set_direction`, ...) as Ada identifiers.
- No RAII — GPIO pins aren't acquired/released resources in ESP-IDF's
  model, so this doesn't even come up the way it does for I2C/SPI
  bus/device handles.
- `alire.toml`/`.gpr` mirror `espidf_driver_i2c`: `depends-on espidf =
  "*"`, `generate_gpr = true`, mixed Ada+C library project, `Library_Name`
  `"adaespidf_driver_gpio"`, `selftest/` + `[[actions]] type = "test"`.

## The real ESP-IDF GPIO API surface

From `driver/gpio.h` and `hal/gpio_types.h`:

- **All enums are plain, stable, hand-mirror-safe values** — a real
  contrast with SPI's SoC-defined clock-source enum. No `__enum_*` shim
  needed anywhere in this crate:
  - `gpio_mode_t`: `GPIO_MODE_DISABLE/INPUT/OUTPUT/OUTPUT_OD/
    INPUT_OUTPUT_OD/INPUT_OUTPUT` (bitmask-composed, but fixed values).
  - `gpio_pullup_t`, `gpio_pulldown_t`: 2-value enable/disable enums.
  - `gpio_pull_mode_t`: `GPIO_PULLUP_ONLY/PULLDOWN_ONLY/PULLUP_PULLDOWN`.
  - `gpio_int_type_t`: `GPIO_INTR_DISABLE=0` .. `GPIO_INTR_HIGH_LEVEL=5`.
  - `gpio_drive_cap_t`: `GPIO_DRIVE_CAP_0` .. `_3` (deferred, see below).
- **`gpio_config_t`** is the one struct: `pin_bit_mask` (`uint64_t`
  bitmask — configures multiple pins in one call, not a single pin
  number), `mode`, `pull_up_en`, `pull_down_en`, `intr_type`, plus a
  **SoC-conditional** `hys_ctrl_mode` field (only present when
  `SOC_GPIO_SUPPORT_PIN_HYS_FILTER` is set at ESP-IDF compile time). That
  conditional field is exactly the case the opaque-`Storage_Array` +
  C-shim pattern (from `espidf_driver_spi`) exists for — Ada can't see
  the SoC capability macro, so hand-mirroring this struct risks silently
  wrong layout on chips where the field doesn't exist. Use the shim
  pattern here even though most of this crate doesn't need it.
- **Linkability risk specific to this header**: several functions are
  wrapped in `#if SOC_GPIO_SUPPORT_*` guards (`gpio_deep_sleep_hold_en`/
  `_dis`, `gpio_force_hold_all`/`gpio_force_unhold_all`,
  `gpio_wakeup_enable_on_hp_periph_powerdown_sleep`, ETM-related). A naive
  `pragma Import` binding a symbol that doesn't exist on ESP32 (LX6) would
  fail at *link* time, not compile time — confirm per-symbol availability
  against `esp32`'s actual `soc_caps.h` before binding anything in that
  category, or simply exclude them from v1 scope (see below).

## v1 scope

In scope — everything needed to drive a pin as a plain digital output or
input, plus basic pull/drive configuration:

- `gpio_config` (via the struct pattern above)
- `gpio_reset_pin`
- `gpio_set_direction`
- `gpio_input_enable` / `gpio_output_enable` / `gpio_output_disable`
- `gpio_set_level`
- `gpio_get_level` (returns `int`, not `esp_err_t` — see above)
- `gpio_set_pull_mode`, `gpio_pullup_en`/`_dis`, `gpio_pulldown_en`/`_dis`

Deferred to a later stage, once something actually needs it:

- Interrupts: `gpio_set_intr_type`, `gpio_intr_enable`/`_disable`,
  `gpio_isr_register`, `gpio_install_isr_service`,
  `gpio_isr_handler_add`/`_remove`. (Will matter once a sensor/interrupt
  peripheral driver needs it — not needed for SPI/display work.)
- Sleep/wake/hold functions, drive capability get/set, open-drain,
  `gpio_dump_io_configuration`/`gpio_get_io_config` (introspection),
  ETM (`driver/gpio_etm.h`) — all `#if SOC_GPIO_SUPPORT_*`-guarded or
  power-management-specific, no current consumer.

## Staged plan

### Stage 1 — Crate skeleton
`alire.toml`, `espidf_driver_gpio.gpr`, `selftest/` — mirroring
`espidf_driver_i2c`'s structure exactly (see conventions above).

### Stage 2 — `ESPIDF.Driver.GPIO` — shared enums
Hand-mirror `gpio_mode_t`, `gpio_pullup_t`, `gpio_pulldown_t`,
`gpio_pull_mode_t`, `gpio_int_type_t` as Ada enums with representation
clauses matching the real values above. No shim needed.

### Stage 3 — `gpio_config_t` + `gpio_config`
Opaque `Storage_Array`-backed struct, sized via
`__ada_sizeof_gpio_config_t`; `Initialize` procedure covering
`pin_bit_mask`/`mode`/`pull_up_en`/`pull_down_en`/`intr_type`, with
`hys_ctrl_mode` exposed only if confirmed present on the target SoC (or
simply always attempted via the shim, since the C shim compiles against
the real header and will just not have that field to set on chips
without it — decide the exact shape when writing this stage).

### Stage 4 — Direct pin control functions
`gpio_reset_pin`, `gpio_set_direction`, `gpio_input_enable`,
`gpio_output_enable`/`_disable`, `gpio_set_level`, `gpio_get_level`
(note the `int` return), `gpio_set_pull_mode`, `gpio_pullup_en`/`_dis`,
`gpio_pulldown_en`/`_dis` — all direct-named functions, all take
`ESPIDF.Driver.gpio_num_t` (the existing type, not a new one) plus the
Stage 2 enums where relevant.

### Stage 5 — C shim (`source/ada_espidf_gpio.c`)
`__ada_sizeof_gpio_config_t` and its field-setter, matching the
`espidf_driver_i2c`/`espidf_driver_spi` shim pattern.

### Stage 6 — selftest: drive the CYD's onboard RGB LED
Unlike I2C/SPI (which need a peripheral wired to the bus to test anything
meaningful), GPIO selftest can be fully self-contained on the CYD with no
extra wiring at all — it has an onboard RGB LED:

| Colour | GPIO |
|---|---|
| Red   | 4  |
| Green | 16 |
| Blue  | 17 |

**Active-low**: `gpio_set_level (pin, 0)` turns the LED *on*, `1` turns it
*off* — easy to get backwards, worth a code comment where it's used.

Test sequence: `gpio_set_direction` each pin to `GPIO_MODE_OUTPUT` (or
via `gpio_config`, to also exercise Stage 3), then cycle red → green →
blue → all off, with a `delay` between each so it's visible. This
directly exercises `gpio_set_direction`/`gpio_config`, `gpio_set_level`,
and implicitly `gpio_reset_pin` (reset-then-configure at the start) — the
core of Stage 4's scope — on real hardware, visually, without a
multimeter or scope. Good candidate for the `[[actions]] type = "test"`
entry, matching how `espidf_driver_i2c`'s `selftest/` is wired up.

### Stage 7 — Real hardware validation
The Stage 6 LED sequence *is* the real hardware validation for this
crate's core scope — visible proof `gpio_config`/`gpio_set_direction`/
`gpio_set_level` work correctly on real LX6 silicon, no separate step
needed. What's still open after that: unblocking `espidf_driver_spi`'s
manual-CS mode and the ILI9341 DC/RESET pins as the next real consumer.
Same standing lesson as everything else in this project: a clean build
isn't evidence of correctness until it's been exercised on real
hardware — the RGB LED test is what makes that true for this crate
specifically, rather than a deferred promise.
