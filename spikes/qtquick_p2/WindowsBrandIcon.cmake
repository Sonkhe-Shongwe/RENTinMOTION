# MinGW windres forwards -I/-D flags through a preprocessor command string.
# Compile this standalone, header-free icon with only relative input/output
# names, so source/build directories containing spaces remain supported.
function(rim_add_mingw_brand_icon target)
    set(resource "${CMAKE_CURRENT_SOURCE_DIR}/WindowsBrandIcon.rc")
    set(icon "${CMAKE_CURRENT_SOURCE_DIR}/assets/brand/RENTinMOTION-dark.ico")
    set(object "${CMAKE_CURRENT_BINARY_DIR}/WindowsBrandIcon.o")
    add_custom_command(OUTPUT "${object}"
        COMMAND "${CMAKE_COMMAND}" -E copy_if_different "${resource}" "WindowsBrandIcon.rc"
        COMMAND "${CMAKE_COMMAND}" -E copy_if_different "${icon}" "RENTinMOTION-dark.ico"
        COMMAND "${CMAKE_RC_COMPILER}" --input-format=rc --output-format=coff --input=WindowsBrandIcon.rc --output=WindowsBrandIcon.o
        WORKING_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}"
        DEPENDS "${resource}" "${icon}" "${CMAKE_CURRENT_SOURCE_DIR}/WindowsBrandIcon.cmake"
        BYPRODUCTS "${CMAKE_CURRENT_BINARY_DIR}/WindowsBrandIcon.rc" "${CMAKE_CURRENT_BINARY_DIR}/RENTinMOTION-dark.ico"
        COMMENT "Compile standalone RENTinMOTION Windows icon"
        VERBATIM)
    set_source_files_properties("${object}" PROPERTIES GENERATED TRUE EXTERNAL_OBJECT TRUE)
    target_sources(${target} PRIVATE "${object}")
endfunction()
