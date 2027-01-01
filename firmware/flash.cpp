#include "flash.h"

inline bool address_in_range(uint32_t addr) {
    return addr < FLASH_BLOCK_SIZE * FLASH_BLOCK_COUNT;
}

#ifndef DC_SIMULATOR
    #include <flash/flash_nrf5x.h>

    void flash::init() {}

    uint8_t flash::read(uint32_t addr) {
        uint8_t data;

        if (!address_in_range(addr)) {
            return 0;
        }

        if (flash_nrf5x_read(&data, FLASH_START + addr, 1) != 1) {
            return 0;
        }

        return data;
    }

    bool flash::write(uint32_t addr, const uint8_t* data, uint32_t length) {
        addr &= 0xFFFFFFFC;
        length &= 0xFFFFFFFC;

        if (length == 0) {
            return true;
        }

        if (!address_in_range(addr) || !address_in_range(addr + length - 1)) {
            return false;
        }

        if (flash_nrf5x_write(FLASH_START + addr, data, length) != 0) {
            return false;
        }

        flash_nrf5x_flush();

        return true;
    }

    bool flash::erase(uint32_t addr) {
        if (!address_in_range(addr)) {
            return false;
        }

        flash_nrf5x_flush();

        return flash_nrf5x_erase(FLASH_START + addr);
    }
#else
    #include <emscripten.h>
    #include <emscripten/bind.h>

    uint8_t* flash_data = nullptr;

    EM_JS(void, send_flash_data_changes, (uint8_t* data, uint32_t size), {
        updateFlashData(new Uint8ClampedArray(HEAPU8.buffer.slice(data), 0, size));
    });

    bool ensure_flash() {
        if (flash_data) {
            return true;
        }

        flash_data = (uint8_t*)malloc(FLASH_BLOCK_SIZE * FLASH_BLOCK_COUNT);

        if (!flash_data) {
            return false;
        }

        memset(flash_data, 0xFF, FLASH_BLOCK_SIZE * FLASH_BLOCK_COUNT);

        return true;
    }

    void set_flash(uint8_t* data, size_t length) {
        if (length > FLASH_BLOCK_SIZE * FLASH_BLOCK_COUNT) {
            length = FLASH_BLOCK_SIZE * FLASH_BLOCK_COUNT;
        }

        for (size_t i = 0; i < length; i++) {
            flash_data[i] = data[i];
        }
    }

    EMSCRIPTEN_BINDINGS(dc_flash) {
        emscripten::function("flash_set", set_flash, emscripten::allow_raw_pointers());
    }

    void flash::init() {
        ensure_flash();
    }

    uint8_t flash::read(uint32_t addr) {
        if (!address_in_range(addr)) {
            return 0;
        }

        if (!ensure_flash()) {
            return 0;
        }

        return flash_data[addr];
    }

    bool flash::write(uint32_t addr, const uint8_t* data, uint32_t length) {
        addr &= 0xFFFFFFFC;
        length &= 0xFFFFFFFC;

        if (length == 0) {
            return true;
        }

        if (!address_in_range(addr) || !address_in_range(addr + length - 1)) {
            return false;
        }

        if (!ensure_flash()) {
            return false;
        }

        for (uint32_t i = 0; i < length; i++) {
            flash_data[addr + i] &= data[i];
        }

        send_flash_data_changes(flash_data, FLASH_BLOCK_SIZE * FLASH_BLOCK_COUNT);

        return true;
    }

    bool flash::erase(uint32_t addr) {
        if (!address_in_range(addr)) {
            return false;
        }

        if (!ensure_flash()) {
            return false;
        }

        memset(
            flash_data + ((addr / FLASH_BLOCK_SIZE) * FLASH_BLOCK_SIZE),
            0xFF,
            FLASH_BLOCK_SIZE
        );

        send_flash_data_changes(flash_data, FLASH_BLOCK_SIZE * FLASH_BLOCK_COUNT);

        return true;
    }
#endif