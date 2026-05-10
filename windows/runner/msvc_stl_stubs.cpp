// Stub implementations for MSVC 17.1+ vectorized STL intrinsics.
// The Firebase C++ SDK prebuilts were compiled with VS 2022 17.1+ which
// emits calls to these symbols. Providing scalar fallbacks here allows
// linking with older toolchains while preserving correct behaviour.

#include <cstddef>
#include <cstdint>

extern "C" {

// Scalar fallback for __std_remove_8 (vectorized std::remove for 8-byte types).
// Signature matches the MSVC STL internal ABI.
void* __cdecl __std_remove_8(void* const _First,
                              void* const _Last,
                              const std::uint64_t _Val) {
    std::uint64_t* first  = static_cast<std::uint64_t*>(_First);
    std::uint64_t* last   = static_cast<std::uint64_t*>(_Last);
    std::uint64_t* result = first;
    for (; first != last; ++first) {
        if (*first != _Val) {
            *result++ = *first;
        }
    }
    return result;
}

// Scalar fallback for __std_find_last_of_trivial_pos_1
// (vectorized std::basic_string::find_last_of for char).
// Returns the 0-based position of the last match, or (size_t)-1 if none.
std::size_t __cdecl __std_find_last_of_trivial_pos_1(
    const void* const _Haystack, const std::size_t _Hay_length,
    const void* const _Needle,   const std::size_t _Needle_length) {
    const char* hay    = static_cast<const char*>(_Haystack);
    const char* needle = static_cast<const char*>(_Needle);
    for (std::size_t i = _Hay_length; i > 0; --i) {
        const char c = hay[i - 1];
        for (std::size_t j = 0; j < _Needle_length; ++j) {
            if (c == needle[j]) {
                return i - 1;
            }
        }
    }
    return static_cast<std::size_t>(-1);
}

} // extern "C"
