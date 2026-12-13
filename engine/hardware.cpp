// Windows x64 hardware probe. Numbers only, no machine identifiers.
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <dxgi1_4.h>
#include <cstdio>

int main() {
    IDXGIFactory1 *factory=nullptr;
    unsigned long long dedicated=0, budget=0, used=0;
    if (SUCCEEDED(CreateDXGIFactory1(__uuidof(IDXGIFactory1), reinterpret_cast<void**>(&factory)))) {
        for (UINT i=0;; ++i) {
            IDXGIAdapter1 *adapter=nullptr;
            if (FAILED(factory->EnumAdapters1(i,&adapter))) break;
            DXGI_ADAPTER_DESC1 desc{};
            if (SUCCEEDED(adapter->GetDesc1(&desc)) && !(desc.Flags & DXGI_ADAPTER_FLAG_SOFTWARE)
                && desc.DedicatedVideoMemory > dedicated) {
                dedicated=desc.DedicatedVideoMemory;
                budget=used=0;
                IDXGIAdapter3 *v3=nullptr;
                if (SUCCEEDED(adapter->QueryInterface(__uuidof(IDXGIAdapter3),reinterpret_cast<void**>(&v3)))) {
                    DXGI_QUERY_VIDEO_MEMORY_INFO info{};
                    if (SUCCEEDED(v3->QueryVideoMemoryInfo(0,DXGI_MEMORY_SEGMENT_GROUP_LOCAL,&info))) {
                        budget=info.Budget;
                        used=info.CurrentUsage;
                    }
                    v3->Release();
                }
            }
            adapter->Release();
        }
        factory->Release();
    }
    int count=0, version=0;
    if (auto mod=LoadLibraryExW(L"nvcuda.dll",nullptr,LOAD_LIBRARY_SEARCH_SYSTEM32)) {
        auto init=reinterpret_cast<int(WINAPI*)(unsigned)>(GetProcAddress(mod,"cuInit"));
        auto query=reinterpret_cast<int(WINAPI*)(int*)>(GetProcAddress(mod,"cuDeviceGetCount"));
        auto driver=reinterpret_cast<int(WINAPI*)(int*)>(GetProcAddress(mod,"cuDriverGetVersion"));
        if (init && driver && query && !init(0) && !query(&count) && count>0) driver(&version);
        FreeLibrary(mod);
    }
    // DXGI process budget differs from physical free VRAM. Query NVML if installed.
    unsigned long long free_bytes=0, total=0;
    if (auto mod=LoadLibraryExW(L"nvml.dll",nullptr,LOAD_LIBRARY_SEARCH_SYSTEM32)) {
        struct Memory { unsigned long long total,free,used; };
        auto init=reinterpret_cast<int(*)()>(GetProcAddress(mod,"nvmlInit_v2"));
        auto stop=reinterpret_cast<int(*)()>(GetProcAddress(mod,"nvmlShutdown"));
        auto device=reinterpret_cast<int(*)(unsigned,void**)>(GetProcAddress(mod,"nvmlDeviceGetHandleByIndex_v2"));
        auto memory=reinterpret_cast<int(*)(void*,Memory*)>(GetProcAddress(mod,"nvmlDeviceGetMemoryInfo"));
        if (init && stop && device && memory && !init()) {
            void *gpu=nullptr;
            Memory info{};
            if (!device(0,&gpu) && !memory(gpu,&info)) {
                free_bytes=info.free;
                total=info.total;
            }
            stop();
        }
        FreeLibrary(mod);
    }
    std::printf("{\"dedicated\":%llu,\"budget\":%llu,\"used\":%llu,\"nv_free\":%llu,\"nv_total\":%llu,\"cuda\":%d}\n",
        dedicated,budget,used,free_bytes,total,version);
    return 0;
}
