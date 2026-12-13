#include "Scanner.h"
#include <mach-o/dyld.h>
#include <mach/mach.h>
#include <string.h>
#include <stdlib.h>

bool ParsePattern(const std::string& pattern,
                  std::vector<uint8_t>& bytes,
                  std::vector<uint8_t>& mask) {
    bytes.clear(); mask.clear();
    size_t i = 0;
    while (i < pattern.size()) {
        while (i < pattern.size() && pattern[i] == ' ') i++;
        if (i >= pattern.size()) break;
        if (pattern[i] == '?') {
            bytes.push_back(0); mask.push_back(0);
            i++;
            if (i < pattern.size() && pattern[i] == '?') i++;
        } else {
            if (i + 1 >= pattern.size()) return false;
            char tmp[3] = {pattern[i], pattern[i + 1], 0};
            bytes.push_back((uint8_t)strtoul(tmp, nullptr, 16));
            mask.push_back(0xFF);
            i += 2;
        }
    }
    return !bytes.empty();
}

static const struct mach_header* ImageForName(const char* name) {
    for (uint32_t i = 0; i < _dyld_image_count(); i++) {
        const char* path = _dyld_get_image_name(i);
        if (path && strstr(path, name)) return _dyld_get_image_header(i);
    }
    return nullptr;
}

uintptr_t ScanPattern(const char* moduleName, const char* pattern) {
    if (!moduleName || !pattern) return 0;
    std::vector<uint8_t> bytes, mask;
    if (!ParsePattern(pattern, bytes, mask)) return 0;

    const struct mach_header* hdr = ImageForName(moduleName);
    if (!hdr) return 0;

    // Walk load commands to find __TEXT segment bounds.
    uintptr_t base = (uintptr_t)hdr;
    const uint8_t* p = (const uint8_t*)hdr + sizeof(mach_header_64);
    uintptr_t textAddr = 0, textSize = 0;
    for (uint32_t i = 0; i < hdr->ncmds; i++) {
        const struct load_command* lc = (const struct load_command*)p;
        if (lc->cmd == LC_SEGMENT_64) {
            const struct segment_command_64* seg = (const struct segment_command_64*)lc;
            if (strncmp(seg->segname, "__TEXT", 6) == 0) {
                textAddr = seg->vmaddr;
                textSize = seg->vmsize;
                break;
            }
        }
        p += lc->cmdsize;
    }
    if (!textAddr || !textSize) return 0;

    const uint8_t* start = (const uint8_t*)textAddr;
    const uint8_t* end = start + textSize - bytes.size();
    for (const uint8_t* cur = start; cur < end; cur++) {
        bool ok = true;
        for (size_t j = 0; j < bytes.size(); j++) {
            if ((cur[j] & mask[j]) != (bytes[j] & mask[j])) { ok = false; break; }
        }
        if (ok) return (uintptr_t)cur; // cur is already an absolute VA
    }
    return 0;
}
