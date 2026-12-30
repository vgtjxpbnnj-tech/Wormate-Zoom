#import <Foundation/Foundation.h>
#import <dlfcn.h>
#import <dispatch/dispatch.h>

typedef void* (*fn_domain_get)(void);
typedef void* (*fn_thread_attach)(void*);
typedef void* (*fn_asm_open)(void*, const char*);
typedef void* (*fn_asm_image)(void*);
typedef void* (*fn_class_from_name)(void*, const char*, const char*);
typedef void* (*fn_method_from_name)(void*, const char*, int);
typedef void* (*fn_runtime_invoke)(void*, void*, void**, void**);

static fn_domain_get        p_domain_get;
static fn_thread_attach     p_thread_attach;
static fn_asm_open          p_asm_open;
static fn_asm_image         p_asm_image;
static fn_class_from_name   p_class_from_name;
static fn_method_from_name  p_method_from_name;
static fn_runtime_invoke    p_runtime_invoke;

static void* g_handle;
static void* g_camera_class;
static void* g_m_get_main;
static void* g_m_set_ortho;
static int   g_ready;

static int load_symbols(void) {
    if (g_ready) return 1;
    if (!g_handle) {
        NSString* exe = [[NSBundle mainBundle] executablePath];
        NSString* path = [[exe stringByDeletingLastPathComponent]
            stringByAppendingPathComponent:@"Frameworks/UnityFramework.framework/UnityFramework"];
        g_handle = dlopen(path.UTF8String, RTLD_LAZY);
        if (!g_handle)
            g_handle = dlopen("@rpath/UnityFramework.framework/UnityFramework", RTLD_LAZY);
        if (!g_handle) return 0;
    }

    p_domain_get       = (fn_domain_get)dlsym(g_handle, "il2cpp_domain_get");
    p_thread_attach    = (fn_thread_attach)dlsym(g_handle, "il2cpp_thread_attach");
    p_asm_open         = (fn_asm_open)dlsym(g_handle, "il2cpp_domain_assembly_open");
    p_asm_image        = (fn_asm_image)dlsym(g_handle, "il2cpp_assembly_get_image");
    p_class_from_name  = (fn_class_from_name)dlsym(g_handle, "il2cpp_class_from_name");
    p_method_from_name = (fn_method_from_name)dlsym(g_handle, "il2cpp_class_get_method_from_name");
    p_runtime_invoke   = (fn_runtime_invoke)dlsym(g_handle, "il2cpp_runtime_invoke");

    if (!p_domain_get || !p_thread_attach || !p_asm_open || !p_asm_image ||
        !p_class_from_name || !p_method_from_name || !p_runtime_invoke) return 0;

    void* domain = p_domain_get();
    if (!domain) return 0;
    p_thread_attach(domain);

    const char* asm_names[] = {
        "UnityEngine.CoreModule.dll",
        "UnityEngine.dll",
        "Assembly-CSharp.dll",
        NULL
    };

    for (int i = 0; asm_names[i] != NULL && !g_camera_class; i++) {
        void* asm_ = p_asm_open(domain, asm_names[i]);
        if (!asm_) continue;
        void* img = p_asm_image(asm_);
        if (!img) continue;
        g_camera_class = p_class_from_name(img, "UnityEngine", "Camera");
    }
    if (!g_camera_class) return 0;

    g_m_get_main  = p_method_from_name(g_camera_class, "get_main", 0);
    g_m_set_ortho = p_method_from_name(g_camera_class, "set_orthographicSize", 1);
    if (!g_m_get_main || !g_m_set_ortho) return 0;

    g_ready = 1;
    return 1;
}

static void apply_zoom(void) {
    if (!load_symbols()) return;

    void* camera = p_runtime_invoke(g_m_get_main, NULL, NULL, NULL);
    if (!camera) return;

    float size = 12.0f;
    void* params[1] = { &size };
    p_runtime_invoke(g_m_set_ortho, camera, params, NULL);
}

__attribute__((constructor)) static void wormate_zoom_init(void) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        apply_zoom();

        dispatch_source_t timer = dispatch_source_create(
            DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
        dispatch_source_set_timer(timer, dispatch_time(DISPATCH_TIME_NOW, 0),
                                  50 * NSEC_PER_MSEC, 10 * NSEC_PER_MSEC);
        dispatch_source_set_event_handler(timer, ^{ apply_zoom(); });
        dispatch_resume(timer);
    });
}
