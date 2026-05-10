// No-op stub for firebase_core on Windows.
// Firebase Cloud Messaging has no Windows desktop support.
// This satisfies the linker reference from generated_plugin_registrant.cc
// while avoiding the firebase_cpp_sdk MSVC version incompatibility.

extern "C" void FirebaseCorePluginCApiRegisterWithRegistrar(void* registrar) {
  // no-op on Windows
}
