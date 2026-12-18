// hardware/attiny85_watchdog.c
// Independent Safety Watchdog & Power Supervisor for Render Zero / Model Zero
// Clock: 1 MHz Internal RC Oscillator (CKDIV8 fuse programmed)
#define F_CPU 1000000UL

#include <avr/io.h>
#include <avr/interrupt.h>
#include <avr/wdt.h>
#include <util/delay.h>
#include <stdint.h>
#include <stdbool.h>

#define PIN_HB_IN        PB0  // Pin 5: Heartbeat toggle input from FPGA
#define PIN_KILL_OUT     PB1  // Pin 6: Active-HIGH enables 1.2V LDO; LOW cuts power
#define PIN_ARM_SW_LED   PB2  // Pin 7: Physical ARM/KILL switch sense
#define PIN_VCORE_ADC    PB3  // Pin 2: ADC3 - 1.2V Core Voltage Monitor
#define PIN_TEMP_ADC     PB4  // Pin 3: ADC2 - Board NTC Thermistor (>85 C cutoff)

// The default window is 1.20 V +/- 5% measured against the nominal internal
// 2.56 V, 10-bit ADC reference: [1.14/2.56*1023, 1.26/2.56*1023] = [456, 504].
#ifndef WATCHDOG_CAL_VREF_2400MV
#define ADC_VCORE_MIN    456
#define ADC_VCORE_MAX    504
#else
// Optional board-calibrated profile: use only when the installed bandgap/divider
// has been measured as 2.40 V. The corresponding 1.14/1.26 V window is 486/537.
#define ADC_VCORE_MIN    486
#define ADC_VCORE_MAX    537
#endif
#define ADC_TEMP_85C_MIN 128
#define HB_TIMEOUT_TICKS 50   // 50 * 10 ms = 500 ms heartbeat timeout

typedef enum {
    STATE_POWER_ON = 0,
    STATE_DISARMED_IDLE,
    STATE_ARMED_ACTIVE,
    STATE_EMERGENCY_TRIPPED
} watchdog_state_t;

static uint16_t read_adc(uint8_t channel) {
    // ATtiny25/45/85 ADMUX Table 17-3: REFS2:0=110 selects internal 2.56 V.
    // REFS2=0, REFS1|REFS0=011 is reserved; 111 uses PB0/AREF and collides with SDA.
    ADMUX = (1 << REFS2) | (1 << REFS1) | (channel & 0x0F);
    ADCSRA |= (1 << ADSC);
    while (ADCSRA & (1 << ADSC));
    return ADC;
}

static void trip_kill_switch(void) {
    PORTB &= ~(1 << PIN_KILL_OUT);
}

int main(void) {
    DDRB  = (1 << PIN_KILL_OUT);
    PORTB = (1 << PIN_KILL_OUT) | (1 << PIN_ARM_SW_LED);
    ADCSRA = (1 << ADEN) | (1 << ADPS1) | (1 << ADPS0);

    _delay_ms(2000);
    wdt_enable(WDTO_1S);

    watchdog_state_t state = (PINB & (1 << PIN_ARM_SW_LED))
        ? STATE_ARMED_ACTIVE
        : STATE_DISARMED_IDLE;

    uint8_t last_hb_level = (PINB & (1 << PIN_HB_IN));
    uint8_t hb_idle_ticks = 0;

    while (1) {
        wdt_reset();

        if (state == STATE_EMERGENCY_TRIPPED) {
            trip_kill_switch();
            continue;
        }

        if (!(PINB & (1 << PIN_ARM_SW_LED))) {
            state = STATE_EMERGENCY_TRIPPED;
            trip_kill_switch();
            continue;
        }

        if (state == STATE_ARMED_ACTIVE) {
            uint16_t vcore_counts = read_adc(3);
            if (vcore_counts < ADC_VCORE_MIN || vcore_counts > ADC_VCORE_MAX) {
                state = STATE_EMERGENCY_TRIPPED;
                trip_kill_switch();
                continue;
            }

            uint16_t temp_counts = read_adc(2);
            if (temp_counts < ADC_TEMP_85C_MIN) {
                state = STATE_EMERGENCY_TRIPPED;
                trip_kill_switch();
                continue;
            }

            uint8_t curr_hb_level = (PINB & (1 << PIN_HB_IN));
            if (curr_hb_level != last_hb_level) {
                last_hb_level = curr_hb_level;
                hb_idle_ticks = 0;
            } else {
                hb_idle_ticks++;
                if (hb_idle_ticks >= HB_TIMEOUT_TICKS) {
                    state = STATE_EMERGENCY_TRIPPED;
                    trip_kill_switch();
                    continue;
                }
            }
        }
        _delay_ms(10);
    }
    return 0;
}
