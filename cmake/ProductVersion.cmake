# Flutter's pubspec is the product version source. The build ordinal maps to
# the Windows fourth component and the Apple bundle build number.
set(LITEARC_VERSION_FILE "${CMAKE_CURRENT_LIST_DIR}/../frontend/flutter/pubspec.yaml")
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS "${LITEARC_VERSION_FILE}")
file(STRINGS "${LITEARC_VERSION_FILE}" version_line REGEX "^version: ")
if(NOT version_line MATCHES "^version: (([0-9]+)\\.([0-9]+)\\.([0-9]+)(-[0-9A-Za-z.-]+)?)\\+([0-9]+)$")
    message(FATAL_ERROR "Expected a product SemVer and numeric build ordinal in ${LITEARC_VERSION_FILE}")
endif()
set(LITEARC_PRODUCT_VERSION "${CMAKE_MATCH_1}")
set(LITEARC_VERSION_MAJOR "${CMAKE_MATCH_2}")
set(LITEARC_VERSION_MINOR "${CMAKE_MATCH_3}")
set(LITEARC_VERSION_PATCH "${CMAKE_MATCH_4}")
set(LITEARC_BUILD_NUMBER "${CMAKE_MATCH_6}")
set(LITEARC_NUMERIC_VERSION "${LITEARC_VERSION_MAJOR}.${LITEARC_VERSION_MINOR}.${LITEARC_VERSION_PATCH}")
