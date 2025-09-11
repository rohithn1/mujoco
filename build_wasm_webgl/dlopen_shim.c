#ifdef __EMSCRIPTEN__
#include <emscripten.h>
#endif

// Forward declaration of the JS library function
extern int force_dlopen_stub(void);

EMSCRIPTEN_KEEPALIVE
int use_stub() {
    return force_dlopen_stub(); // ensures JS library is included
}
