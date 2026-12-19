#include <stddef.h>
#include <stdint.h>

/*
 * Fast iOS 6 compatibility shims for memory routines.
 * Compiled with -fno-builtin -O3 so Clang emits tight ARMv7 word/NEON loops
 * without binding to iOS 7+ libsystem_platform.dylib symbols.
 */

void *memcpy(void *dst, const void *src, size_t n) {
    uint8_t *d = (uint8_t *)dst;
    const uint8_t *s = (const uint8_t *)src;

    if (n >= 16 && (((uintptr_t)d & 3u) == ((uintptr_t)s & 3u))) {
        while (((uintptr_t)d & 3u) != 0) {
            *d++ = *s++;
            --n;
        }
        uint32_t *dw = (uint32_t *)d;
        const uint32_t *sw = (const uint32_t *)s;
        while (n >= 16) {
            dw[0] = sw[0];
            dw[1] = sw[1];
            dw[2] = sw[2];
            dw[3] = sw[3];
            dw += 4;
            sw += 4;
            n -= 16;
        }
        while (n >= 4) {
            *dw++ = *sw++;
            n -= 4;
        }
        d = (uint8_t *)dw;
        s = (const uint8_t *)sw;
    }
    while (n--) *d++ = *s++;
    return dst;
}

void *memmove(void *dst, const void *src, size_t n) {
    uint8_t *d = (uint8_t *)dst;
    const uint8_t *s = (const uint8_t *)src;
    if (d == s || n == 0) return dst;

    if (d < s) {
        return memcpy(dst, src, n);
    }

    d += n;
    s += n;
    if (n >= 16 && (((uintptr_t)d & 3u) == ((uintptr_t)s & 3u))) {
        while (((uintptr_t)d & 3u) != 0) {
            *--d = *--s;
            --n;
        }
        uint32_t *dw = (uint32_t *)d;
        const uint32_t *sw = (const uint32_t *)s;
        while (n >= 16) {
            dw -= 4;
            sw -= 4;
            dw[3] = sw[3];
            dw[2] = sw[2];
            dw[1] = sw[1];
            dw[0] = sw[0];
            n -= 16;
        }
        while (n >= 4) {
            *--dw = *--sw;
            n -= 4;
        }
        d = (uint8_t *)dw;
        s = (const uint8_t *)sw;
    }
    while (n--) *--d = *--s;
    return dst;
}

void *memset(void *dst, int c, size_t n) {
    uint8_t *d = (uint8_t *)dst;
    uint8_t v = (uint8_t)c;

    if (n >= 16) {
        while (((uintptr_t)d & 3u) != 0) {
            *d++ = v;
            --n;
        }
        uint32_t w = (uint32_t)v;
        w |= w << 8;
        w |= w << 16;
        uint32_t *dw = (uint32_t *)d;
        while (n >= 16) {
            dw[0] = w;
            dw[1] = w;
            dw[2] = w;
            dw[3] = w;
            dw += 4;
            n -= 16;
        }
        while (n >= 4) {
            *dw++ = w;
            n -= 4;
        }
        d = (uint8_t *)dw;
    }
    while (n--) *d++ = v;
    return dst;
}

int memcmp(const void *s1, const void *s2, size_t n) {
    const uint8_t *a = (const uint8_t *)s1;
    const uint8_t *b = (const uint8_t *)s2;

    if (n >= 8 && (((uintptr_t)a & 3u) == ((uintptr_t)b & 3u))) {
        while (((uintptr_t)a & 3u) != 0) {
            if (*a != *b) return (int)*a - (int)*b;
            ++a;
            ++b;
            --n;
        }
        const uint32_t *aw = (const uint32_t *)a;
        const uint32_t *bw = (const uint32_t *)b;
        while (n >= 4) {
            if (*aw != *bw) break;
            ++aw;
            ++bw;
            n -= 4;
        }
        a = (const uint8_t *)aw;
        b = (const uint8_t *)bw;
    }
    while (n--) {
        if (*a != *b) return (int)*a - (int)*b;
        ++a;
        ++b;
    }
    return 0;
}

void *memchr(const void *s, int c, size_t n) {
    const uint8_t *p = (const uint8_t *)s;
    uint8_t v = (uint8_t)c;
    while (n--) {
        if (*p == v) return (void *)p;
        ++p;
    }
    return NULL;
}

void memset_pattern16(void *b, const void *pattern16, size_t len) {
    uint8_t *d = (uint8_t *)b;
    const uint8_t *p = (const uint8_t *)pattern16;

    if (len >= 16 && (((uintptr_t)d & 3u) == 0) && (((uintptr_t)p & 3u) == 0)) {
        const uint32_t *pw = (const uint32_t *)p;
        uint32_t p0 = pw[0], p1 = pw[1], p2 = pw[2], p3 = pw[3];
        uint32_t *dw = (uint32_t *)d;
        while (len >= 16) {
            dw[0] = p0;
            dw[1] = p1;
            dw[2] = p2;
            dw[3] = p3;
            dw += 4;
            len -= 16;
        }
        d = (uint8_t *)dw;
    }
    for (size_t i = 0; i < len; ++i) {
        d[i] = p[i & 15u];
    }
}
