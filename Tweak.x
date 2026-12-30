#import <Foundation/Foundation.h>
#import <substrate.h>
#import <dlfcn.h>

static const float kZoom = 2.0f;

static void (*orig_setOrtho)(void *, float);
static void hook_setOrtho(void *i, float s) { orig_setOrtho(i, s * kZoom); }

static void (*orig_setFOV)(void *, float);
static void hook_setFOV(void *i, float f) { orig_setFOV(i, f * kZoom); }

%ctor {
    void *h = dlopen("/Frameworks/UnityFramework.framework/UnityFramework", RTLD_LAZY);
    if (!h) h = dlopen("@rpath/UnityFramework.framework/UnityFramework", RTLD_LAZY);
    if (!h) return;

    typedef void *(*d_get_t)(void);
    typedef void *(*d_open_t)(void *, const char *);
    typedef void *(*a_img_t)(void *);
    typedef void *(*c_name_t)(void *, const char *, const char *);
    typedef void *(*m_name_t)(void *, const char *, int);

    d_get_t  d_get  = (d_get_t)dlsym(h, "il2cpp_domain_get");
    d_open_t d_open = (d_open_t)dlsym(h, "il2cpp_domain_assembly_open");
    a_img_t  a_img  = (a_img_t)dlsym(h, "il2cpp_assembly_get_image");
    c_name_t c_name = (c_name_t)dlsym(h, "il2cpp_class_from_name");
    m_name_t m_name = (m_name_t)dlsym(h, "il2cpp_class_get_method_from_name");

    if (!d_get || !d_open || !a_img || !c_name || !m_name) return;

    void *dom   = d_get();
    void *asm_  = d_open(dom, "Assembly-CSharp.dll");
    if (!asm_) return;
    void *img   = a_img(asm_);
    if (!img) return;
    void *klass = c_name(img, "UnityEngine", "Camera");
    if (!klass) return;

    void *mo = m_name(klass, "set_orthographicSize", 1);
    if (mo) { void *p = *(void **)mo; if (p) MSHookFunction(p, (void *)hook_setOrtho, (void **)&orig_setOrtho); }

    void *mf = m_name(klass, "set_fieldOfView", 1);
    if (mf) { void *p = *(void **)mf; if (p) MSHookFunction(p, (void *)hook_setFOV, (void **)&orig_setFOV); }
}
