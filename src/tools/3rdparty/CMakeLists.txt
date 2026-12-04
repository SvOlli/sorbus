
# thumb simulator build as a library
add_library(thumb_sim STATIC
   thumb-sim/library/alu.cpp
   thumb-sim/library/branch.cpp
   thumb-sim/library/decode.cpp
   thumb-sim/library/execute.cpp
   thumb-sim/library/fetch.cpp
   thumb-sim/library/lsu.cpp
   thumb-sim/library/memory.cpp
   thumb-sim/library/misc.cpp
   thumb-sim/library/processor.cpp
   thumb-sim/library/regfile.cpp
   thumb-sim/library/stats.cpp
   )
target_include_directories(thumb_sim PUBLIC
   ${CMAKE_CURRENT_SOURCE_DIR}/thumb-sim/include
   )

# thumb simulator executeable
add_executable(thumb_simulator
   thumb-sim/library/simulator.cpp
   )
target_link_libraries(thumb_simulator PRIVATE thumb_sim)
#target_compile_definitions(thumb_simulator PRIVATE -DDEBUG_ENABLED=DEBUG_ENABLED)
#target_compile_definitions(thumb_sim PRIVATE -DDEBUG_ENABLED=DEBUG_ENABLED)
