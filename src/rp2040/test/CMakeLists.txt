function(add_thumb_test test_name linker_script)
   set(test_sources ${ARGN})
   set(test_linker_script
      "${CMAKE_CURRENT_SOURCE_DIR}/${linker_script}"
   )
   set(test_binary
      "${CMAKE_CURRENT_BINARY_DIR}/${test_name}.bin"
   )
   set_property(GLOBAL APPEND PROPERTY THUMB_TEST_BINARIES
      "${test_binary}"
   )
   set_property(GLOBAL APPEND PROPERTY THUMB_TEST_TARGETS
      "${test_name}_bin"
   )

   add_executable(${test_name} ${test_sources})

   target_compile_options(${test_name} PRIVATE
      -mcpu=cortex-m0
      -mthumb
      -O2
      -fno-short-enums
      -ffreestanding
      -mfloat-abi=soft
      -ffunction-sections
      -fdata-sections
      -fno-builtin
      -fno-stack-protector
      -fomit-frame-pointer
      -DNDEBUG
   )
   target_compile_definitions(${test_name} PRIVATE -DTEST_CODE=1)

   target_link_options(${test_name} PRIVATE
   -mcpu=cortex-m0
   -mthumb
   -nostdlib
   -static
   "LINKER:--gc-sections"
   "LINKER:-T,${test_linker_script}"
   )

   target_link_libraries(${test_name} PRIVATE hardware_regs)

   set_property(TARGET ${test_name} APPEND PROPERTY LINK_DEPENDS
   "${test_linker_script}"
   )

   add_custom_command(
      OUTPUT "${test_binary}"
      COMMAND "${CMAKE_OBJCOPY}" "$<TARGET_FILE:${test_name}>"
               -O binary "${test_binary}"
      DEPENDS ${test_name}
      VERBATIM
   )

   add_custom_target(${test_name}_bin ALL DEPENDS "${test_binary}")
endfunction()

add_thumb_test(tight_bus_loop memmap.ld startup.S main.c ../jam/bus_loop.S)
