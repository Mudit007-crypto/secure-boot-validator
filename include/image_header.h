#ifndef IMAGE_HEADER_H
#define IMAGE_HEADER_H

#include <stdint.h>

#define IMAGE_MAGIC 0xB00710ADu
#define IMAGE_VERSION 1u
#define IMAGE_HEADER_SIZE 512u

typedef struct __attribute__((packed)) {
    uint32_t magic;
    uint32_t version;
    uint32_t payload_size;
    uint32_t crc32;
    uint8_t reserved[IMAGE_HEADER_SIZE - 16u];
} image_header_t;

#endif
