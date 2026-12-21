find_package(Threads REQUIRED)
set(httplib_url "https://raw.githubusercontent.com/yhirose/cpp-httplib/v0.72.0")
set(deps "${CMAKE_BINARY_DIR}/_deps")
file(MAKE_DIRECTORY "${deps}")
# CMake reuses the local file if it already matches EXPECTED_HASH.
file(DOWNLOAD "${httplib_url}/httplib.h" "${deps}/httplib.h"
  EXPECTED_HASH SHA256=f80415b523826eba32ce12cbcea998e90b0af70074216335baa1b61c677e5ed6
  TLS_VERIFY ON TIMEOUT 90)
file(DOWNLOAD "${httplib_url}/LICENSE" "${CMAKE_BINARY_DIR}/httplib-LICENSE"
  EXPECTED_HASH SHA256=4b45cbe16d7b71b89ae6127e26e0d90a029198ca5e958ad8e3d0b8bbed364d8b
  TLS_VERIFY ON TIMEOUT 90)

add_executable(swucpc-api src/main.cpp)
target_include_directories(swucpc-api SYSTEM PRIVATE "${deps}")
target_link_libraries(swucpc-api PRIVATE Threads::Threads)
configure_file(../frontend/index.html "${CMAKE_BINARY_DIR}/index.html" @ONLY)
