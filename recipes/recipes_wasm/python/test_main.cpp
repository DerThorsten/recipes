#include <Python.h>

extern "C" int run_python(const char * code)
{
    Py_Initialize();

    // PyRun_SimpleString returns 0 on success, -1 on exception
    int res = PyRun_SimpleString(code);
    int status = 0;

    if (res != 0) {
        // PyErr_Print prints the formatted exception and traceback to stderr
        PyErr_Print();
        status = 1; // Indicate Python execution error
    }

    if (Py_FinalizeEx() < 0) {
        status = 2; // Indicate finalization error
    }

    return status;
}

// --- call trampoline (Python/emscripten_trampoline.c) ----------------------
// _PyRuntime.emscripten_trampoline != 0 <=> the wasm-gc trampoline is used
// (no JS frames when python calls C functions, needed for JSPI stack switching)
#include <cstring>
extern "C" {
    extern const int _PyEM_EMSCRIPTEN_TRAMPOLINE_OFFSET;
    extern char _PyRuntime[];
}

extern "C" int uses_wasm_gc_trampoline()
{
    void* trampoline = nullptr;
    std::memcpy(&trampoline, _PyRuntime + _PyEM_EMSCRIPTEN_TRAMPOLINE_OFFSET, sizeof(trampoline));
    return trampoline != nullptr ? 1 : 0;
}

#ifdef __EMSCRIPTEN_PTHREADS__
// --- python on a pthread ----------------------------------------------------
// start_python runs run_python on a new thread and returns immediately;
// python_status is -1 while it runs, then the return code of run_python.
// The main runtime thread has to stay in its event loop while python threads
// load extension modules: emscripten syncs a dlopen to the main thread
// asynchronously, a main thread blocked in python (e.g. Thread.join) deadlocks.
#include <atomic>
#include <cstdlib>
#include <pthread.h>

static std::atomic<int> python_status_value{0};

static void* python_thread_main(void* arg)
{
    char* code = static_cast<char*>(arg);
    int status = run_python(code);
    std::free(code);
    python_status_value = status;
    return nullptr;
}

extern "C" int start_python(const char* code)
{
    python_status_value = -1;
    pthread_attr_t attr;
    pthread_attr_init(&attr);
    pthread_attr_setstacksize(&attr, 32 * 1024 * 1024);
    pthread_attr_setdetachstate(&attr, PTHREAD_CREATE_DETACHED);
    pthread_t thread;
    int err = pthread_create(&thread, &attr, python_thread_main, strdup(code));
    pthread_attr_destroy(&attr);
    return err;
}

extern "C" int python_status()
{
    return python_status_value;
}
#endif

// 1 <=> built with -pthread (threads flavour of the compiler, variant_threads.yaml)
extern "C" int has_threads()
{
#ifdef __EMSCRIPTEN_PTHREADS__
    return 1;
#else
    return 0;
#endif
}

extern "C" int pointer_size()
{
    return static_cast<int>(sizeof(void*));
}
