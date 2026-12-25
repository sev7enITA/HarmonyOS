cmake_minimum_required(VERSION 3.5.0)
project(native_bridge)

set(NATIVERENDER_ROOT_PATH ${CMAKE_CURRENT_SOURCE_DIR})
include_directories(${NATIVERENDER_ROOT_PATH})

add_library(verify_rust_core STATIC IMPORTED)
set_target_properties(verify_rust_core PROPERTIES
    IMPORTED_LOCATION ${NATIVERENDER_ROOT_PATH}/libs/${OHOS_ARCH}/libverify_rust_core.a
)

add_library(native_bridge SHARED napi_init.cpp)
target_link_libraries(native_bridge PUBLIC libace_napi.z.so verify_rust_core)
