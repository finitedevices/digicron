#include <Arduino.h>

#ifndef DC_SIMULATOR
    #include <bluefruit.h>
    #include "Adafruit_TinyUSB.h"
#else
    #include <emscripten.h>
#endif

#include "display.h"
#include "input.h"
#include "flash.h"
#include "proc.h"

#ifndef DC_SIMULATOR
    BLEDis bledis;
    BLEDfu bledfu;
#endif

void setup() {
    #ifndef DC_SIMULATOR
        Bluefruit.begin();
        Bluefruit.setTxPower(0);
        Bluefruit.setName("DIGICRON");

        bledis.setModel("Finite DIGICRON");
        bledis.setManufacturer("Finite Devices");
        bledis.begin();

        bledfu.begin();

        Bluefruit.Advertising.addFlags(BLE_GAP_ADV_FLAGS_LE_ONLY_GENERAL_DISC_MODE);
        Bluefruit.Advertising.addTxPower();
        Bluefruit.Advertising.addService(bledis);
        Bluefruit.Advertising.addService(bledfu);
        Bluefruit.ScanResponse.addName();
        Bluefruit.Advertising.setInterval(32, 244);
        Bluefruit.Advertising.setFastTimeout(30);
        Bluefruit.Advertising.start(10);
    #endif

    display::init();
    input::init();
    flash::init();
    proc::init();
}

void loop() {
    input::poll();
    proc::step();

    display::render(proc::ram + 0x7F00);
}

#ifdef DC_SIMULATOR

int main(int argc, char** argv) {
    setup();

    emscripten_set_main_loop(loop, 0, true);

    return 0;
}

#endif