idf_component_register(REQUIRES esp_driver_gpio)
#  esp_driver_gpio (driver/gpio.h) is not in main's default REQUIRES set
#  -- only the lower-level esp_hal_gpio HAL is (hal/gpio_types.h). REQUIRES
#  here makes main link against it, but does NOT make its include dir
#  appear in app_main's INTERFACE_INCLUDE_DIRECTORIES below -- that
#  generator expression only reads app_main's own directly-set property,
#  it does not transitively flatten dependencies' include dirs (that
#  flattening is a normal-compile-rule behavior, not something a
#  generator expression read inside a custom command gets automatically).
#  So esp_driver_gpio's own include dir has to be pulled in explicitly,
#  from its actual CMake target name (__idf_<component>, confirmed from
#  the build log's own object file paths).

ExternalProject_Add(app_main_build
    PREFIX ${COMPONENT_DIR}
    SOURCE_DIR ${COMPONENT_DIR}
    BUILD_IN_SOURCE 1
    BUILD_ALWAYS 1
    CONFIGURE_COMMAND ""
    BUILD_COMMAND alr build -- -cargs:c -DESP_PLATFORM
        "-D$<JOIN:$<TARGET_PROPERTY:app_main,INTERFACE_COMPILE_DEFINITIONS>,$<SEMICOLON>-D>"
        "-I$<JOIN:$<TARGET_PROPERTY:app_main,INTERFACE_INCLUDE_DIRECTORIES>,$<SEMICOLON>-I>"
        "-I$<JOIN:$<TARGET_PROPERTY:__idf_esp_driver_gpio,INTERFACE_INCLUDE_DIRECTORIES>,$<SEMICOLON>-I>"
    COMMAND_EXPAND_LISTS
    INSTALL_COMMAND ""
    BUILD_BYPRODUCTS ${COMPONENT_DIR}/../.objs/app_main.o
)

add_prebuilt_library(app_main "${COMPONENT_LIB}" REQUIRES freertos)

target_link_libraries(
    ${COMPONENT_LIB} INTERFACE ${COMPONENT_DIR}/../.objs/app_main.o)
