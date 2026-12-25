.syntax unified
.cpu cortex-m3
.thumb

.section .isr_vector, "a", %progbits
.align 2
.global __Vectors
.global __Vectors_End
.type __Vectors, %object
__Vectors:
    .word _estack
    .word Reset_Handler
    .word NMI_Handler
    .word HardFault_Handler
    .word MemManage_Handler
    .word BusFault_Handler
    .word UsageFault_Handler
    .word 0
    .word 0
    .word 0
    .word 0
    .word SVC_Handler
    .word DebugMon_Handler
    .word 0
    .word PendSV_Handler
    .word SysTick_Handler

    .word GPIOA_Handler
    .word GPIOB_Handler
    .word GPIOC_Handler
    .word GPIOD_Handler
    .word GPIOE_Handler
    .word UART0_Handler
    .word UART1_Handler
    .word SSI0_Handler
    .word I2C0_Handler
    .word PWMFault_Handler
    .word PWMGenerator0_Handler
    .word PWMGenerator1_Handler
    .word PWMGenerator2_Handler
    .word QEI0_Handler
    .word ADC0Sequence0_Handler
    .word ADC0Sequence1_Handler
    .word ADC0Sequence2_Handler
    .word ADC0Sequence3_Handler
    .word Watchdog_Handler
    .word Timer0A_Handler
    .word Timer0B_Handler
    .word Timer1A_Handler
    .word Timer1B_Handler
    .word Timer2A_Handler
    .word Timer2B_Handler
    .word Comparator0_Handler
    .word Comparator1_Handler
    .word Comparator2_Handler
    .word SystemControl_Handler
    .word FlashControl_Handler
    .word GPIOF_Handler
    .word GPIOG_Handler
    .word GPIOH_Handler
    .word UART2_Handler
    .word SSI1_Handler
    .word Timer3A_Handler
    .word Timer3B_Handler
    .word I2C1_Handler
    .word QEI1_Handler
    .word CAN0_Handler
    .word CAN1_Handler
    .word CAN2_Handler
    .word Ethernet_Handler
    .word Hibernate_Handler
    .word USB0_Handler
    .word PWMGenerator3_Handler
    .word UDMASoftware_Handler
    .word UDMAError_Handler
    .word 0
    .word 0
    .word 0
    .word 0
    .word 0
    .word 0
    .word 0
    .word 0
    .word 0
    .word 0
    .word 0
    .word 0
    .word 0
    .word 0
    .word 0
    .word 0
__Vectors_End:
.size __Vectors, __Vectors_End - __Vectors

.section .text.Reset_Handler, "ax", %progbits
.align 2
.global Reset_Handler
.type Reset_Handler, %function
.thumb_func
Reset_Handler:
    ldr r0, =_sidata
    ldr r1, =_sdata
    ldr r2, =_edata
.Lcopy_data:
    cmp r1, r2
    bcs .Lclear_bss_start
    ldr r3, [r0], #4
    str r3, [r1], #4
    b .Lcopy_data

.Lclear_bss_start:
    ldr r1, =_sbss
    ldr r2, =_ebss
    movs r3, #0
.Lclear_bss:
    cmp r1, r2
    bcs .Lcall_main
    str r3, [r1], #4
    b .Lclear_bss

.Lcall_main:
    cpsie i
    bl main
.Lhalt:
    b .Lhalt
.size Reset_Handler, . - Reset_Handler
.ltorg

.section .text.Default_Handler, "ax", %progbits
.align 2
.global Default_Handler
.type Default_Handler, %function
.thumb_func
Default_Handler:
    b Default_Handler
.size Default_Handler, . - Default_Handler

.macro WEAK_DEFAULT_HANDLER handler
    .weak \handler
    .thumb_set \handler, Default_Handler
.endm

WEAK_DEFAULT_HANDLER NMI_Handler
WEAK_DEFAULT_HANDLER HardFault_Handler
WEAK_DEFAULT_HANDLER MemManage_Handler
WEAK_DEFAULT_HANDLER BusFault_Handler
WEAK_DEFAULT_HANDLER UsageFault_Handler
WEAK_DEFAULT_HANDLER SVC_Handler
WEAK_DEFAULT_HANDLER DebugMon_Handler
WEAK_DEFAULT_HANDLER PendSV_Handler
WEAK_DEFAULT_HANDLER SysTick_Handler

WEAK_DEFAULT_HANDLER GPIOA_Handler
WEAK_DEFAULT_HANDLER GPIOB_Handler
WEAK_DEFAULT_HANDLER GPIOC_Handler
WEAK_DEFAULT_HANDLER GPIOD_Handler
WEAK_DEFAULT_HANDLER GPIOE_Handler
WEAK_DEFAULT_HANDLER UART0_Handler
WEAK_DEFAULT_HANDLER UART1_Handler
WEAK_DEFAULT_HANDLER SSI0_Handler
WEAK_DEFAULT_HANDLER I2C0_Handler
WEAK_DEFAULT_HANDLER PWMFault_Handler
WEAK_DEFAULT_HANDLER PWMGenerator0_Handler
WEAK_DEFAULT_HANDLER PWMGenerator1_Handler
WEAK_DEFAULT_HANDLER PWMGenerator2_Handler
WEAK_DEFAULT_HANDLER QEI0_Handler
WEAK_DEFAULT_HANDLER ADC0Sequence0_Handler
WEAK_DEFAULT_HANDLER ADC0Sequence1_Handler
WEAK_DEFAULT_HANDLER ADC0Sequence2_Handler
WEAK_DEFAULT_HANDLER ADC0Sequence3_Handler
WEAK_DEFAULT_HANDLER Watchdog_Handler
WEAK_DEFAULT_HANDLER Timer0A_Handler
WEAK_DEFAULT_HANDLER Timer0B_Handler
WEAK_DEFAULT_HANDLER Timer1A_Handler
WEAK_DEFAULT_HANDLER Timer1B_Handler
WEAK_DEFAULT_HANDLER Timer2A_Handler
WEAK_DEFAULT_HANDLER Timer2B_Handler
WEAK_DEFAULT_HANDLER Comparator0_Handler
WEAK_DEFAULT_HANDLER Comparator1_Handler
WEAK_DEFAULT_HANDLER Comparator2_Handler
WEAK_DEFAULT_HANDLER SystemControl_Handler
WEAK_DEFAULT_HANDLER FlashControl_Handler
WEAK_DEFAULT_HANDLER GPIOF_Handler
WEAK_DEFAULT_HANDLER GPIOG_Handler
WEAK_DEFAULT_HANDLER GPIOH_Handler
WEAK_DEFAULT_HANDLER UART2_Handler
WEAK_DEFAULT_HANDLER SSI1_Handler
WEAK_DEFAULT_HANDLER Timer3A_Handler
WEAK_DEFAULT_HANDLER Timer3B_Handler
WEAK_DEFAULT_HANDLER I2C1_Handler
WEAK_DEFAULT_HANDLER QEI1_Handler
WEAK_DEFAULT_HANDLER CAN0_Handler
WEAK_DEFAULT_HANDLER CAN1_Handler
WEAK_DEFAULT_HANDLER CAN2_Handler
WEAK_DEFAULT_HANDLER Ethernet_Handler
WEAK_DEFAULT_HANDLER Hibernate_Handler
WEAK_DEFAULT_HANDLER USB0_Handler
WEAK_DEFAULT_HANDLER PWMGenerator3_Handler
WEAK_DEFAULT_HANDLER UDMASoftware_Handler
WEAK_DEFAULT_HANDLER UDMAError_Handler
