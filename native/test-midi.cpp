// Exercise the shipping menu, routing and reconnection code with two isolated WinMM inputs.
#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#define UNICODE
#define _UNICODE
#include <windows.h>
#include <mmsystem.h>
#include <vector>
#include <string>
#include <cstdio>
#include <cstdlib>
#include <map>
#include <stdexcept>
#include <algorithm>

static std::vector<std::wstring> ins={L"Encoder",L"GLM Tray MIDI"}, testOutputs;
static std::vector<DWORD> sent;
static std::map<std::wstring,HMIDIIN> live;
static UINT_PTR nextHandle=100;
static UINT FakeInCount(){return static_cast<UINT>(ins.size());}
static UINT FakeOutCount(){return static_cast<UINT>(testOutputs.size());}
static MMRESULT FakeInCaps(UINT id,MIDIINCAPSW *c,UINT){wcscpy_s(c->szPname,ins.at(id).c_str());return 0;}
static MMRESULT FakeOutCaps(UINT id,MIDIOUTCAPSW *c,UINT){wcscpy_s(c->szPname,testOutputs.at(id).c_str());return 0;}
static MMRESULT FakeOpenIn(HMIDIIN *h,UINT id,DWORD_PTR,DWORD_PTR,DWORD){
    *h=reinterpret_cast<HMIDIIN>(++nextHandle);live[ins.at(id)]=*h;return 0;
}
static MMRESULT FakeCloseIn(HMIDIIN h){
    for(auto i=live.begin();i!=live.end();++i) if(i->second==h){live.erase(i);break;}
    return 0;
}
static MMRESULT FakeInOperation(HMIDIIN){return 0;}
static MMRESULT FakeOpenOut(HMIDIOUT *h,UINT id,DWORD_PTR,DWORD_PTR,DWORD){
    *h=reinterpret_cast<HMIDIOUT>(static_cast<UINT_PTR>(id)+20);return 0;
}
static MMRESULT FakeCloseOut(HMIDIOUT){return 0;}
static MMRESULT FakeShort(HMIDIOUT,DWORD word){sent.push_back(word);return 0;}
#define midiInGetNumDevs FakeInCount
#define midiOutGetNumDevs FakeOutCount
#define midiInGetDevCapsW FakeInCaps
#define midiOutGetDevCapsW FakeOutCaps
#define midiInOpen FakeOpenIn
#define midiInStop FakeInOperation
#define midiInStart FakeInOperation
#define midiInReset FakeInOperation
#define midiInClose FakeCloseIn
#define midiOutOpen FakeOpenOut
#define midiOutClose FakeCloseOut
#define midiOutShortMsg FakeShort
#define GLMTRAY_MIDI_FIXTURE
#include "midi-router.cpp"

static void Check(bool ok,const char* label){
    if(!ok)throw std::runtime_error(label);
    puts(label);
}
static UINT MenuCommand(MidiRouter& router,int submenu,const wchar_t *label){
    HMENU parent=CreatePopupMenu();router.AddMenu(parent);
    HMENU menu=GetSubMenu(parent,0);
    if(submenu>=0)menu=GetSubMenu(menu,submenu);
    UINT result=0;
    for(int i=0;i<GetMenuItemCount(menu);++i){
        wchar_t text[256]{};GetMenuStringW(menu,static_cast<UINT>(i),text,256,MF_BYPOSITION);
        if(std::wstring(text).find(label)==0){result=GetMenuItemID(menu,i);break;}
    }
    DestroyMenu(parent);return result;
}
static void Click(MidiRouter& r,int sub,const wchar_t *label){
    auto command=MenuCommand(r,sub,label);
    if(!command || !r.Command(command))throw std::runtime_error("Menu control unavailable");
}
static void Data(MidiRouter& r,HMIDIIN input,DWORD word){r.Message(MM_MIM_DATA,reinterpret_cast<WPARAM>(input),word);}
int main(){
    HWND window=CreateWindowW(L"STATIC",L"GLM MIDI fixture",0,0,0,1,1,HWND_MESSAGE,nullptr,nullptr,nullptr);
    int result=0;
    try {
        MidiRouter r;r.Start(window);
        Click(r,2,L"Encoder");
        Check(live.empty() && sent.empty(),"Disabled routing does not open inputs or send data");
        Click(r,-1,L"启用"); Check(live.empty(),"Absent dedicated output leaves existing MIDI inputs free");
        testOutputs={L"External Synth",L"GLM Tray MIDI"};r.Message(WM_TIMER,RefreshTimer,0);
        Click(r,3,L"Encoder");
        Check(live.size()==1 && !MenuCommand(r,2,L"GLM Tray MIDI"),"Connects the selected input and excludes its own bus");
        Data(r,live.at(L"Encoder"),0x7f16b0);Data(r,live.at(L"Encoder"),0x7f16b0);
        Check(sent==std::vector<DWORD>{0x7f16b0,0x0016b0,0x7f16b0,0x0016b0},"Two CC22 detents produce two independent presses and releases");
        sent.clear();ins.push_back(L"Stream Deck MIDI");r.Message(WM_TIMER,RefreshTimer,0);Click(r,2,L"Stream Deck MIDI");
        Data(r,live.at(L"Encoder"),0x7f15b0);Data(r,live.at(L"Stream Deck MIDI"),0x7f16b0);
        Data(r,live.at(L"Encoder"),0x4014b0);Data(r,live.at(L"Encoder"),0x7f16b1);Data(r,live.at(L"Encoder"),0xf8);
        Data(r,live.at(L"Stream Deck MIDI"),0x7f1990);
        Check(sent==std::vector<DWORD>{0x7f15b0,0x0015b0,0x7f16b0,0x4014b0,0x7f16b1,0x7f1990},
              "Both sources share the bus; other controls, channels and notes are unchanged; clocks are filtered");
        sent.clear();auto obsolete=live.at(L"Encoder");ins.erase(ins.begin());r.Message(WM_TIMER,RefreshTimer,0);
        Data(r,obsolete,0x7f16b0);Check(live.size()==1 && sent.empty(),"Disconnected input sends no stale volume command");
        ins.push_back(L"Encoder");r.Message(WM_TIMER,RefreshTimer,0);
        Check(live.size()==2 && sent.empty(),"Reordered and late devices reconnect silently");
        ins.push_back(L"Encoder");r.Message(WM_TIMER,RefreshTimer,0);
        Check(live.size()==1 && !live.count(L"Encoder"),"Ambiguous duplicate names never select another controller");
        ins.pop_back();r.Stop();
        MidiRouter second;second.Start(window);
        Check(live.size()==2 && sent.empty(),"Saved inputs survive helper restart without replay");
        Click(second,-1,L"启用");Check(live.empty() && sent.empty(),"Turning off releases all devices");
    } catch(const std::exception& e){fprintf(stderr,"FAIL %s\n",e.what());result=1;}
    RegDeleteTreeW(HKEY_CURRENT_USER,FixtureKey.c_str());
    DestroyWindow(window);return result;
}
