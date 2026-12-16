/*
 * Proxy de version.dll para carregar o UE4SS no servidor Windows rodando sob Wine.
 * Motivo: o executável do servidor importa VERSION.dll, mas não carrega dwmapi.dll
 * (o proxy padrão do UE4SS), então o UE4SS nunca inicia no servidor headless.
 * Este proxy repassa todas as funções para o version.dll do sistema e carrega ue4ss\UE4SS.dll.
 * Compilar (Linux): x86_64-w64-mingw32-gcc -shared -O2 -o version.dll version_proxy.c version.def -s
 */
#include <windows.h>

static HMODULE real = NULL;

static FARPROC pega(const char *nome) {
    if (!real) {
        char caminho[MAX_PATH];
        GetSystemDirectoryA(caminho, MAX_PATH);
        lstrcatA(caminho, "\\version.dll");
        real = LoadLibraryA(caminho);
    }
    return real ? GetProcAddress(real, nome) : NULL;
}

#define REPASSA(ret, nome, params, args)                         \
    typedef ret (WINAPI *t_##nome) params;                       \
    ret WINAPI p_##nome params {          \
        t_##nome fn_ = (t_##nome)pega(#nome);                      \
        return fn_ ? fn_ args : (ret)0;                            \
    }

REPASSA(BOOL, GetFileVersionInfoA, (LPCSTR a, DWORD b, DWORD c, LPVOID d), (a, b, c, d))
REPASSA(BOOL, GetFileVersionInfoW, (LPCWSTR a, DWORD b, DWORD c, LPVOID d), (a, b, c, d))
REPASSA(BOOL, GetFileVersionInfoExA, (DWORD f, LPCSTR a, DWORD b, DWORD c, LPVOID d), (f, a, b, c, d))
REPASSA(BOOL, GetFileVersionInfoExW, (DWORD f, LPCWSTR a, DWORD b, DWORD c, LPVOID d), (f, a, b, c, d))
REPASSA(DWORD, GetFileVersionInfoSizeA, (LPCSTR a, LPDWORD b), (a, b))
REPASSA(DWORD, GetFileVersionInfoSizeW, (LPCWSTR a, LPDWORD b), (a, b))
REPASSA(DWORD, GetFileVersionInfoSizeExA, (DWORD f, LPCSTR a, LPDWORD b), (f, a, b))
REPASSA(DWORD, GetFileVersionInfoSizeExW, (DWORD f, LPCWSTR a, LPDWORD b), (f, a, b))
REPASSA(DWORD, VerFindFileA, (DWORD a, LPCSTR b, LPCSTR c, LPCSTR d, LPSTR e, PUINT f, LPSTR g, PUINT h), (a, b, c, d, e, f, g, h))
REPASSA(DWORD, VerFindFileW, (DWORD a, LPCWSTR b, LPCWSTR c, LPCWSTR d, LPWSTR e, PUINT f, LPWSTR g, PUINT h), (a, b, c, d, e, f, g, h))
REPASSA(DWORD, VerInstallFileA, (DWORD a, LPCSTR b, LPCSTR c, LPCSTR d, LPCSTR e, LPCSTR f, LPSTR g, PUINT h), (a, b, c, d, e, f, g, h))
REPASSA(DWORD, VerInstallFileW, (DWORD a, LPCWSTR b, LPCWSTR c, LPCWSTR d, LPCWSTR e, LPCWSTR f, LPWSTR g, PUINT h), (a, b, c, d, e, f, g, h))
REPASSA(DWORD, VerLanguageNameA, (DWORD a, LPSTR b, DWORD c), (a, b, c))
REPASSA(DWORD, VerLanguageNameW, (DWORD a, LPWSTR b, DWORD c), (a, b, c))
REPASSA(BOOL, VerQueryValueA, (LPCVOID a, LPCSTR b, LPVOID *c, PUINT d), (a, b, c, d))
REPASSA(BOOL, VerQueryValueW, (LPCVOID a, LPCWSTR b, LPVOID *c, PUINT d), (a, b, c, d))

static DWORD WINAPI carrega_ue4ss(LPVOID unused) {
    (void)unused;
    char caminho[MAX_PATH];
    DWORD n = GetModuleFileNameA(NULL, caminho, MAX_PATH);
    while (n > 0 && caminho[n - 1] != '\\' && caminho[n - 1] != '/') n--;
    caminho[n] = 0;
    lstrcatA(caminho, "ue4ss\\UE4SS.dll");
    LoadLibraryA(caminho);
    return 0;
}

BOOL WINAPI DllMain(HINSTANCE h, DWORD motivo, LPVOID r) {
    (void)r;
    if (motivo == DLL_PROCESS_ATTACH) {
        DisableThreadLibraryCalls(h);
        /* Fora do loader lock: carrega o UE4SS numa thread. */
        HANDLE t = CreateThread(NULL, 0, carrega_ue4ss, NULL, 0, NULL);
        if (t) CloseHandle(t);
    }
    return TRUE;
}
