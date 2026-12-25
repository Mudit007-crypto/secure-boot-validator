#include <stdint.h>

#include "image_header.h"

#define UART0_BASE 0x4000C000u
#define UART_DR (*(volatile uint32_t *)(UART0_BASE + 0x000u))
#define UART_FR (*(volatile uint32_t *)(UART0_BASE + 0x018u))
#define UART_IBRD (*(volatile uint32_t *)(UART0_BASE + 0x024u))
#define UART_FBRD (*(volatile uint32_t *)(UART0_BASE + 0x028u))
#define UART_LCRH (*(volatile uint32_t *)(UART0_BASE + 0x02Cu))
#define UART_CTL (*(volatile uint32_t *)(UART0_BASE + 0x030u))
#define SYSCTL_RCGC1 (*(volatile uint32_t *)0x400FE104u)

#define IMAGE_HEADER_ADDRESS 0x00010000u
#define APP_ADDRESS 0x00010200u
#define FLASH_END_ADDRESS 0x00040000u
#define RAM_START_ADDRESS 0x20000000u
#define RAM_END_ADDRESS 0x20010000u
#define SCB_VTOR (*(volatile uint32_t *)0xE000ED08u)
#define SCB_AIRCR (*(volatile uint32_t *)0xE000ED0Cu)

typedef char header_must_be_512_bytes[
    sizeof(image_header_t) == IMAGE_HEADER_SIZE ? 1 : -1
];

static void uart_init(void)
{
    SYSCTL_RCGC1 |= 1u;
    (void)SYSCTL_RCGC1;
    UART_CTL = 0u;
    UART_IBRD = 6u;
    UART_FBRD = 33u;
    UART_LCRH = (3u << 5) | (1u << 4);
    UART_CTL = (1u << 0) | (1u << 8) | (1u << 9);
}

static void uart_puts(const char *text)
{
    while (*text != '\0') {
        while ((UART_FR & (1u << 5)) != 0u) {
        }
        UART_DR = (uint32_t)*text++;
    }
}

static uint32_t crc32(const uint8_t *data, uint32_t size)
{
    uint32_t crc = 0xFFFFFFFFu;
    uint32_t i;

    for (i = 0u; i < size; ++i) {
        uint32_t bit;
        crc ^= data[i];
        for (bit = 0u; bit < 8u; ++bit) {
            const uint32_t mask = (uint32_t)-(int32_t)(crc & 1u);
            crc = (crc >> 1) ^ (0xEDB88320u & mask);
        }
    }
    return ~crc;
}

static __attribute__((noreturn)) void boot_fail(const char *error_code)
{
    uart_puts(error_code);
    uart_puts(" -> RESET\r\n");
    while ((UART_FR & (1u << 3)) != 0u) {
    }
    __asm volatile("dsb" ::: "memory");
    SCB_AIRCR = 0x05FA0004u;
    __asm volatile("dsb" ::: "memory");
    for (;;) {
    }
}

static void validate_image(const image_header_t *header)
{
    const uint8_t *payload = (const uint8_t *)APP_ADDRESS;
    const uint32_t max_size = FLASH_END_ADDRESS - APP_ADDRESS;

    if (header->magic != IMAGE_MAGIC) {
        boot_fail("ERR_BAD_MAGIC");
    }
    if (header->version != IMAGE_VERSION) {
        boot_fail("ERR_BAD_VERSION");
    }
    if (header->payload_size == 0u) {
        boot_fail("ERR_ZERO_SIZE");
    }
    if (header->payload_size < 8u ||
        header->payload_size > max_size) {
        boot_fail("ERR_BAD_SIZE");
    }
    if (crc32(payload, header->payload_size) != header->crc32) {
        boot_fail("ERR_BAD_CRC");
    }
    const uint32_t *vectors = (const uint32_t *)APP_ADDRESS;
    const uint32_t stack_pointer = vectors[0];
    const uint32_t reset_handler = vectors[1];
    const uint32_t app_end = APP_ADDRESS + header->payload_size;

    if ((stack_pointer & 7u) != 0u ||
        stack_pointer < RAM_START_ADDRESS ||
        stack_pointer > RAM_END_ADDRESS ||
        (reset_handler & 1u) == 0u ||
        (reset_handler & ~1u) < APP_ADDRESS ||
        (reset_handler & ~1u) >= app_end) {
        boot_fail("ERR_BAD_VECTOR");
    }

    uart_puts("BOOT: image valid\r\n");
    __asm volatile("cpsid i" ::: "memory");
    SCB_VTOR = APP_ADDRESS;
    __asm volatile("dsb\nisb" ::: "memory");
    __asm volatile("msr msp, %0\nbx %1"
                   :
                   : "r"(stack_pointer), "r"(reset_handler)
                   : "memory");
    for (;;) {
    }
}

int main(void)
{
    const image_header_t *header =
        (const image_header_t *)IMAGE_HEADER_ADDRESS;

    uart_init();
    uart_puts("BOOT: start\r\n");
    validate_image(header);
    return 0;
}
