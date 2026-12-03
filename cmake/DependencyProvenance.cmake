include_guard(GLOBAL)
find_package(Python3 3.10 REQUIRED COMPONENTS Interpreter)
set(ANANARCHIVER_DEPENDENCY_MANIFEST "${PROJECT_SOURCE_DIR}/out/dependencies/resolved-dependencies.json"
    CACHE FILEPATH "Resolved dependency snapshot produced by init-dependencies.cmake")
set(ANANARCHIVER_QT_SOURCE_OPTIONS
    -DBUILD_SHARED_LIBS=ON
    "-DQT_BUILD_SUBMODULES:STRING=qtbase|qtshadertools|qtdeclarative|qtsvg"
    -DQT_BUILD_EXAMPLES=OFF -DQT_BUILD_TESTS=OFF -DQT_BUILD_BENCHMARKS=OFF
    -DQT_BUILD_TESTS_BY_DEFAULT=OFF -DFEATURE_openssl=OFF
    -DFEATURE_system_zlib=OFF -DFEATURE_system_pcre2=OFF -DFEATURE_system_freetype=OFF
    -DFEATURE_system_harfbuzz=OFF -DFEATURE_system_libb2=OFF -DFEATURE_system_doubleconversion=OFF
    -DFEATURE_system_png=OFF -DFEATURE_system_jpeg=OFF
    -DFEATURE_icu=OFF -DFEATURE_dbus=OFF -DFEATURE_cups=OFF
    -DFEATURE_quickcontrols2_basic=ON -DFEATURE_quickcontrols2_fusion=OFF
    -DFEATURE_quickcontrols2_imagine=OFF -DFEATURE_quickcontrols2_material=OFF
    -DFEATURE_quickcontrols2_universal=OFF -DFEATURE_quickcontrols2_fluentwinui3=OFF
    -DFEATURE_quickcontrols2_windows=OFF -DFEATURE_quickcontrols2_macos=OFF
    -DFEATURE_quickcontrols2_ios=OFF)
if(EXISTS "${ANANARCHIVER_DEPENDENCY_MANIFEST}")
    file(READ "${ANANARCHIVER_DEPENDENCY_MANIFEST}" ananarchiver_resolution)
    string(JSON ananarchiver_source_count ERROR_VARIABLE ananarchiver_resolution_error
        LENGTH "${ananarchiver_resolution}" dependencies)
    if(NOT ananarchiver_resolution_error AND ananarchiver_source_count GREATER 0)
        math(EXPR ananarchiver_last_source "${ananarchiver_source_count} - 1")
        foreach(index RANGE ${ananarchiver_last_source})
            string(JSON source_name GET "${ananarchiver_resolution}" dependencies ${index} name)
            if(source_name STREQUAL "qt")
                string(JSON ANANARCHIVER_RESOLVED_QT_VERSION GET "${ananarchiver_resolution}" dependencies ${index} version)
            endif()
        endforeach()
    endif()
endif()

function(ananarchiver_json_quote output value)
    string(REPLACE "\\" "\\\\" value "${value}")
    string(REPLACE "\"" "\\\"" value "${value}")
    string(REPLACE "\n" "\\n" value "${value}")
    string(REPLACE "\r" "\\r" value "${value}")
    string(REPLACE "\t" "\\t" value "${value}")
    set(${output} "\"${value}\"" PARENT_SCOPE)
endfunction()

function(ananarchiver_configure_dependency_provenance)
    if(NOT ANANARCHIVER_USE_SYSTEM_LIBARCHIVE)
        file(SHA256 "${PROJECT_SOURCE_DIR}/cmake/patches/libarchive-compatibility.patch" libarchive_patch_hash)
        if(ANANARCHIVER_LIBARCHIVE_PATCH_SHA256 AND
                NOT ANANARCHIVER_LIBARCHIVE_PATCH_SHA256 STREQUAL libarchive_patch_hash)
            message(FATAL_ERROR "The configured libarchive patch hash differs from the current build recipe")
        endif()
        set(ANANARCHIVER_LIBARCHIVE_PATCH_SHA256 "${libarchive_patch_hash}")
    endif()
    set(libarchive_cng false)
    if(ANANARCHIVER_LIBARCHIVE_USE_CNG)
        set(libarchive_cng true)
    endif()
    set(source_qt false)
    if(ANANARCHIVER_BUILD_QT AND NOT ANANARCHIVER_USE_SYSTEM_QT)
        set(source_qt true)
    endif()
    set(system_backend false)
    if(ANANARCHIVER_USE_SYSTEM_LIBARCHIVE)
        set(system_backend true)
    endif()
    set(superbuild false)
    if(ANANARCHIVER_SUPERBUILD)
        set(superbuild true)
    endif()
    foreach(variable IN ITEMS PROJECT_SOURCE_DIR CMAKE_BINARY_DIR ANANARCHIVER_DEPENDENCY_PREFIX
            ANANARCHIVER_DEPENDENCY_MANIFEST PROJECT_VERSION LITEARC_PRODUCT_VERSION CMAKE_VERSION CMAKE_GENERATOR
            CMAKE_C_COMPILER_ID CMAKE_C_COMPILER_VERSION CMAKE_CXX_COMPILER_ID CMAKE_CXX_COMPILER_VERSION
            CMAKE_SYSTEM_NAME CMAKE_SYSTEM_PROCESSOR CMAKE_OSX_ARCHITECTURES ANDROID_ABI
            CMAKE_BUILD_TYPE CMAKE_C_FLAGS CMAKE_CXX_FLAGS ANANARCHIVER_QT_BUILD_DIRECTORY
            CMAKE_C_FLAGS_RELEASE CMAKE_CXX_FLAGS_RELEASE CMAKE_C_FLAGS_DEBUG CMAKE_CXX_FLAGS_DEBUG
            CMAKE_C_FLAGS_RELWITHDEBINFO CMAKE_CXX_FLAGS_RELWITHDEBINFO
            CMAKE_C_FLAGS_MINSIZEREL CMAKE_CXX_FLAGS_MINSIZEREL CMAKE_MSVC_RUNTIME_LIBRARY)
        ananarchiver_json_quote(json_${variable} "${${variable}}")
    endforeach()
    set(external_libraries "[]")
    set(qt_options "[]")
    foreach(option IN LISTS ANANARCHIVER_QT_SOURCE_OPTIONS)
        ananarchiver_json_quote(quoted_option "${option}")
        string(JSON option_count LENGTH "${qt_options}")
        string(JSON qt_options SET "${qt_options}" ${option_count} "${quoted_option}")
    endforeach()
    if(ANANARCHIVER_USE_SYSTEM_LIBARCHIVE AND NOT ANANARCHIVER_SUPERBUILD)
        ananarchiver_json_quote(version "${LibArchive_VERSION}")
        ananarchiver_json_quote(location "${LibArchive_LIBRARIES}")
        string(JSON external_libraries SET "${external_libraries}" 0
            "{\"name\":\"libarchive\",\"selection\":\"system\",\"version\":${version},\"location\":${location},\"revision\":null}")
    endif()
    if(ANANARCHIVER_BUILD_QT AND ANANARCHIVER_USE_SYSTEM_QT AND NOT ANANARCHIVER_SUPERBUILD)
        ananarchiver_json_quote(version "${Qt6_VERSION}")
        ananarchiver_json_quote(location "${Qt6_DIR}")
        string(JSON length LENGTH "${external_libraries}")
        string(JSON external_libraries SET "${external_libraries}" ${length}
            "{\"name\":\"Qt\",\"selection\":\"developer-kit\",\"version\":${version},\"location\":${location},\"revision\":null}")
    endif()
    ananarchiver_json_quote(json_qt_windows_patch_sha256 "${ANANARCHIVER_QT_PATCH_SHA256}")
    ananarchiver_json_quote(json_libarchive_patch_sha256 "${ANANARCHIVER_LIBARCHIVE_PATCH_SHA256}")
    ananarchiver_json_quote(json_qtbase_revision "${ANANARCHIVER_QTBASE_REVISION}")
    set(trace_config "${CMAKE_BINARY_DIR}/build-trace-config.json")
    file(WRITE "${trace_config}" "{
  \"root\":${json_PROJECT_SOURCE_DIR}, \"binary\":${json_CMAKE_BINARY_DIR},
  \"prefix\":${json_ANANARCHIVER_DEPENDENCY_PREFIX}, \"manifest\":${json_ANANARCHIVER_DEPENDENCY_MANIFEST},
  \"qt_build_binary\":${json_ANANARCHIVER_QT_BUILD_DIRECTORY},
  \"qt_options\":${qt_options},
  \"qt_windows_patch_sha256\":${json_qt_windows_patch_sha256},
  \"libarchive_patch_sha256\":${json_libarchive_patch_sha256},
  \"qtbase_revision\":${json_qtbase_revision},
  \"superbuild\":${superbuild}, \"source_qt\":${source_qt}, \"system_backend\":${system_backend},
  \"libarchive_cng\":${libarchive_cng},
  \"application_version\":${json_PROJECT_VERSION}, \"product_version\":${json_LITEARC_PRODUCT_VERSION}, \"cmake_version\":${json_CMAKE_VERSION},
  \"generator\":${json_CMAKE_GENERATOR}, \"external_libraries\":${external_libraries},
  \"toolchain\":{
    \"c_compiler\":{\"id\":${json_CMAKE_C_COMPILER_ID},\"version\":${json_CMAKE_C_COMPILER_VERSION}},
    \"cxx_compiler\":{\"id\":${json_CMAKE_CXX_COMPILER_ID},\"version\":${json_CMAKE_CXX_COMPILER_VERSION}},
    \"system\":${json_CMAKE_SYSTEM_NAME}, \"processor\":${json_CMAKE_SYSTEM_PROCESSOR},
    \"osx_architectures\":${json_CMAKE_OSX_ARCHITECTURES}, \"android_abi\":${json_ANDROID_ABI},
    \"build_type\":${json_CMAKE_BUILD_TYPE}, \"c_flags\":${json_CMAKE_C_FLAGS}, \"cxx_flags\":${json_CMAKE_CXX_FLAGS},
    \"c_flags_release\":${json_CMAKE_C_FLAGS_RELEASE}, \"cxx_flags_release\":${json_CMAKE_CXX_FLAGS_RELEASE},
    \"c_flags_debug\":${json_CMAKE_C_FLAGS_DEBUG}, \"cxx_flags_debug\":${json_CMAKE_CXX_FLAGS_DEBUG},
    \"c_flags_relwithdebinfo\":${json_CMAKE_C_FLAGS_RELWITHDEBINFO}, \"cxx_flags_relwithdebinfo\":${json_CMAKE_CXX_FLAGS_RELWITHDEBINFO},
    \"c_flags_minsizerel\":${json_CMAKE_C_FLAGS_MINSIZEREL}, \"cxx_flags_minsizerel\":${json_CMAKE_CXX_FLAGS_MINSIZEREL},
    \"msvc_runtime\":${json_CMAKE_MSVC_RUNTIME_LIBRARY}
  }
}\n")
    set(trace_command "${Python3_EXECUTABLE}" "${PROJECT_SOURCE_DIR}/scripts/build_traceability.py"
        --config "${trace_config}")
    execute_process(COMMAND ${trace_command} --operation prepare COMMAND_ERROR_IS_FATAL ANY)
    add_custom_target(ananarchiver_verify_dependencies
        COMMAND ${trace_command} --operation verify VERBATIM)
    add_custom_target(ananarchiver_build_info ALL
        COMMAND ${trace_command} --operation record
        DEPENDS ananarchiver_verify_dependencies VERBATIM)
    set(ANANARCHIVER_TRACE_COMMAND "${trace_command}" PARENT_SCOPE)
    install(FILES "${CMAKE_BINARY_DIR}/dependency-provenance.json" DESTINATION share/AnAnArchiver)
    if(NOT ANANARCHIVER_USE_SYSTEM_LIBARCHIVE OR source_qt)
        install(FILES "${CMAKE_BINARY_DIR}/resolved-dependencies.json" DESTINATION share/AnAnArchiver)
    endif()
    if(NOT ANANARCHIVER_USE_SYSTEM_LIBARCHIVE)
        install(FILES "${PROJECT_SOURCE_DIR}/cmake/patches/libarchive-compatibility.patch"
            DESTINATION share/AnAnArchiver)
    endif()
endfunction()
