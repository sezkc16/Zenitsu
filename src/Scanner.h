#pragma once
#include <cstddef>
#include <cstdint>
#include <string>
#include <vector>

// Runtime pattern scanner over the loaded game binary (UnityFramework).
// Pattern format: "48 8B 05 ?? ?? ?? ?? C3"  (? = wildcard byte)
// Returns absolute address of first match, or 0.
uintptr_t ScanPattern(const char* moduleName, const char* pattern);

// Parse "AA BB ?? CC" into bytes+mask. Exposed for reuse/testing.
bool ParsePattern(const std::string& pattern,
                  std::vector<uint8_t>& bytes,
                  std::vector<uint8_t>& mask);
