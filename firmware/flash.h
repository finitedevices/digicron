#ifndef FLASH_H_
#define FLASH_H_

#include <Arduino.h>

#define FLASH_BLOCK_COUNT 24
#define FLASH_BLOCK_SIZE 0x1000
#define FLASH_START 0xE5000
#define FLASH_ATTEMPTS 16

namespace flash {
    void init();
    uint8_t read(uint32_t addr);
    bool write(uint32_t addr, const uint8_t* data, uint32_t length);
    bool erase(uint32_t addr);
}

#endif