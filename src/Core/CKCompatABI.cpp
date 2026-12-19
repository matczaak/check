#include <cstdlib>
#include <cstdint>
#include <new>
#include <pthread.h>
#include <typeinfo>

// Compatibility shims for C++ ABI symbols that iPhoneOS10.3.sdk's libc++.1.tbd
// delegates to libc++abi.tbd (which does not exist as a standalone dylib on iOS 6).

void *operator new(std::size_t sz) {
    if (sz == 0) sz = 1;
    void *p = std::malloc(sz);
    if (!p) std::abort();
    return p;
}

void *operator new(std::size_t sz, const std::nothrow_t &) noexcept {
    if (sz == 0) sz = 1;
    return std::malloc(sz);
}

void *operator new[](std::size_t sz) {
    return ::operator new(sz);
}

void *operator new[](std::size_t sz, const std::nothrow_t &nt) noexcept {
    return ::operator new(sz, nt);
}

void operator delete(void *p) noexcept {
    std::free(p);
}

void operator delete(void *p, const std::nothrow_t &) noexcept {
    std::free(p);
}

void operator delete[](void *p) noexcept {
    std::free(p);
}

void operator delete[](void *p, const std::nothrow_t &) noexcept {
    std::free(p);
}

namespace std {
void terminate() noexcept {
    std::abort();
}
} // namespace std

extern "C" {

static pthread_mutex_t gGuardMutex;
static pthread_once_t gGuardOnce = PTHREAD_ONCE_INIT;

static void initGuardMutex(void) {
    pthread_mutexattr_t attr;
    pthread_mutexattr_init(&attr);
    pthread_mutexattr_settype(&attr, PTHREAD_MUTEX_RECURSIVE);
    pthread_mutex_init(&gGuardMutex, &attr);
    pthread_mutexattr_destroy(&attr);
}

int __cxa_guard_acquire(uint64_t *guard_object) {
    uint8_t *bytes = reinterpret_cast<uint8_t *>(guard_object);
    if (__atomic_load_n(bytes, __ATOMIC_ACQUIRE) != 0) return 0;
    pthread_once(&gGuardOnce, initGuardMutex);
    pthread_mutex_lock(&gGuardMutex);
    if (*bytes != 0) {
        pthread_mutex_unlock(&gGuardMutex);
        return 0;
    }
    return 1;
}

void __cxa_guard_release(uint64_t *guard_object) {
    uint8_t *bytes = reinterpret_cast<uint8_t *>(guard_object);
    __atomic_store_n(bytes, 1, __ATOMIC_RELEASE);
    pthread_mutex_unlock(&gGuardMutex);
}

void __cxa_guard_abort(uint64_t *guard_object) {
    pthread_mutex_unlock(&gGuardMutex);
}

void *__cxa_begin_catch(void *exceptionObject) {
    return exceptionObject;
}

void __cxa_end_catch(void) {
}

void *__cxa_allocate_exception(size_t size) {
    return std::malloc(size);
}

void __cxa_free_exception(void *p) {
    std::free(p);
}

void __cxa_throw(void *thrown_exception, void *tinfo, void (*dest)(void *)) {
    std::abort();
}

void __cxa_rethrow(void) {
    std::abort();
}

void *_Unwind_Resume(void *e) {
    std::abort();
    return e;
}

int __gxx_personality_sj0(int version, int actions, uint64_t exceptionClass, void *exceptionObject, void *context) {
    return 0;
}

} // extern "C"
