#pragma once
#include <windows.h>
#include <memory>

class MidiRouter {
    struct Impl;
    std::unique_ptr<Impl> p;
public:
    MidiRouter();
    ~MidiRouter();
    void Start(HWND window);
    void Stop();
    void AddMenu(HMENU parent);
    bool Command(UINT id);
    bool Message(UINT message, WPARAM wp, LPARAM lp);
};
