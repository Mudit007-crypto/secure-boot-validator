#include <stdint.h>

#define UART0_BASE 0x4000C000u
#define UART_DR (*(volatile uint32_t *)(UART0_BASE + 0x000u))
#define UART_FR (*(volatile uint32_t *)(UART0_BASE + 0x018u))
#define UART_IBRD (*(volatile uint32_t *)(UART0_BASE + 0x024u))
#define UART_FBRD (*(volatile uint32_t *)(UART0_BASE + 0x028u))
#define UART_LCRH (*(volatile uint32_t *)(UART0_BASE + 0x02Cu))
#define UART_CTL (*(volatile uint32_t *)(UART0_BASE + 0x030u))
#define SYSCTL_RCGC1 (*(volatile uint32_t *)0x400FE104u)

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

int main(void)
{
    uart_init();
    uart_puts("APP BOOTED OK\r\n");
    for (;;) {
    }
}
