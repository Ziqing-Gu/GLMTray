#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#define UNICODE
#define _UNICODE
#include "midi-router.h"
#include "../midi/control.h"
#include <mmsystem.h>
#include <dbt.h>
#include <roapi.h>
#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.Devices.Enumeration.h>
#include <winrt/Windows.Devices.Midi.h>
#include <algorithm>
#include <map>
#include <set>
#include <string>
#include <vector>
#pragma comment(lib,"winmm.lib")
#pragma comment(lib,"windowsapp.lib")

using std::wstring;
namespace Devices = winrt::Windows::Devices::Enumeration;
namespace Midi = winrt::Windows::Devices::Midi;
namespace {
constexpr UINT Topology = WM_APP + 17;
constexpr UINT_PTR RefreshTimer = 14;
constexpr UINT FirstCommand = 1000;
#ifdef GLMTRAY_MIDI_FIXTURE
const wstring FixtureKey = L"Software\\Qing Audio\\GLMTray-MidiFixture-" + std::to_wstring(GetCurrentProcessId());
const auto Key = FixtureKey.c_str();
#elif defined(GLMTRAY_TESTING)
constexpr auto Key = L"Software\\Qing Audio\\GLMTray-Test\\MIDI";
#else
constexpr auto Key = L"Software\\Qing Audio\\GLMTray\\MIDI";
#endif
constexpr auto Bus = L"GLM Tray MIDI";
constexpr auto BusA = L"GLM Tray MIDI (A)";
constexpr auto BusB = L"GLM Tray MIDI (B)";
bool IsBus(const wstring& name) { return name == Bus || name == BusA || name == BusB; }
wstring MenuText(wstring name) {
    for (size_t i = 0; (i = name.find(L'&',i)) != wstring::npos; i+=2) name.insert(i,1,L'&');
    return name;
}
struct Device { UINT index; wstring name; };
std::vector<Device> Inputs() {
    std::vector<Device> devices;
    for(UINT i=0; i<midiInGetNumDevs(); ++i) {
        MIDIINCAPSW caps{};
        if(midiInGetDevCapsW(i,&caps,sizeof caps)==MMSYSERR_NOERROR && !IsBus(caps.szPname))
            devices.push_back({i,caps.szPname});
    }
    return devices;
}
bool WriteSetting(const wchar_t *subkey, const wstring& name, DWORD value) {
    wstring path = wstring(Key)+subkey;
    if (RegSetKeyValueW(HKEY_CURRENT_USER,path.c_str(),name.c_str(),REG_DWORD,&value,sizeof value)==ERROR_SUCCESS) return true;
    MessageBoxW(nullptr,L"无法保存 MIDI 控制器设置，请检查当前用户的写入权限。",L"GLM Tray",MB_OK | MB_ICONWARNING);
    return false;
}
struct CommandEntry { enum Kind { Enable, Refresh, Select, Steps } kind; wstring name; };
}

struct MidiRouter::Impl {
    HWND window{};
    bool enabled{}, initialized{};
    HMIDIOUT output{};
    wstring outputName, outputProblem;
    std::map<wstring,DWORD> selected; // 1 = normal, 2 = pulse repair.
    std::map<HMIDIIN,wstring> open;
    std::map<wstring,wstring> problems;
    std::vector<CommandEntry> commands;
    Devices::DeviceWatcher inWatcher{nullptr}, outWatcher{nullptr};

    void Read() {
        DWORD value{}, size=sizeof value;
        enabled=RegGetValueW(HKEY_CURRENT_USER,Key,L"Enabled",RRF_RT_REG_DWORD,nullptr,&value,&size)==ERROR_SUCCESS && value!=0;
        HKEY k{};
        if(RegOpenKeyExW(HKEY_CURRENT_USER,(wstring(Key)+L"\\Inputs").c_str(),0,KEY_QUERY_VALUE,&k)!=ERROR_SUCCESS) return;
        for(DWORD i=0;;++i) {
            wchar_t name[256]{}; DWORD chars=256,type{},bytes=sizeof value;
            const auto r=RegEnumValueW(k,i,name,&chars,nullptr,&type,reinterpret_cast<BYTE*>(&value),&bytes);
            if(r!=ERROR_SUCCESS && r!=ERROR_MORE_DATA) break;
            if(r==ERROR_SUCCESS && type==REG_DWORD && (value==1 || value==2) && !IsBus(name)) selected[name]=value;
        }
        RegCloseKey(k);
    }
    void ClosePorts() {
        for(auto const& item: open) { midiInStop(item.first); midiInReset(item.first); midiInClose(item.first); }
        open.clear(); problems.clear();
        // Queued notifications must not be delivered to a newly recycled WinMM handle.
        if(window) { MSG m{}; while(PeekMessageW(&m,window,MM_MIM_DATA,MM_MIM_DATA,PM_REMOVE)) {}
                     while(PeekMessageW(&m,window,MM_MIM_MOREDATA,MM_MIM_MOREDATA,PM_REMOVE)) {} }
        if(output) { midiOutClose(output); output=nullptr; }
        outputName.clear(); outputProblem.clear();
    }
    void Refresh() {
        ClosePorts();
        if(!enabled) return;
        std::map<wstring,std::vector<UINT>> outs;
        for(UINT i=0;i<midiOutGetNumDevs();++i){
            MIDIOUTCAPSW caps{};
            if(midiOutGetDevCapsW(i,&caps,sizeof caps)==MMSYSERR_NOERROR) outs[caps.szPname].push_back(i);
        }
        for(auto name:{Bus,BusA}) {
            auto &ids=outs[name];
            if(ids.empty()) continue;
            if(ids.size()!=1){outputProblem=L"同名输出有多个，请为回环端口使用唯一名称";return;}
            HMIDIOUT handle{};
            if(midiOutOpen(&handle,ids.front(),0,0,CALLBACK_NULL)!=MMSYSERR_NOERROR){outputProblem=L"回环输出正在使用或不可用";return;}
            output=handle;outputName=name;break;
        }
        if(!output){outputProblem=L"等待专用回环端口 GLM Tray MIDI";return;}
        const auto devices=Inputs();
        for(auto const& entry:selected){
            const auto& name=entry.first;
            if(std::count_if(devices.begin(),devices.end(),[&](auto& d){return d.name==name;})!=1){
                problems[name]=L"离线或重名";continue;
            }
            const auto dev=std::find_if(devices.begin(),devices.end(),[&](auto& d){return d.name==name;});
            HMIDIIN input{};
            MMRESULT error=midiInOpen(&input,dev->index,reinterpret_cast<DWORD_PTR>(window),0,CALLBACK_WINDOW);
            if(error==MMSYSERR_NOERROR){
                if(midiInStart(input)==MMSYSERR_NOERROR){open.emplace(input,name);continue;}
                midiInClose(input);
            }
            problems[name]=error==MMSYSERR_ALLOCATED ? L"被其他软件占用" : L"无法连接";
        }
    }
    void Watch(Devices::DeviceWatcher& watcher,const winrt::hstring& selector) {
        auto w=Devices::DeviceInformation::CreateWatcher(selector);
        auto notify=[hwnd=window](auto const&,auto const&){PostMessageW(hwnd,Topology,0,0);};
        w.Added(notify); w.Removed(notify);
        w.Start(); watcher=w;
    }
    void SetWatchers(bool on) {
        if(!on){
            for(auto ptr:{&inWatcher,&outWatcher}){
                if(*ptr){try{(*ptr).Stop();}catch(winrt::hresult_error const&){} *ptr=nullptr;}
            }
            if(initialized){RoUninitialize();initialized=false;}
            return;
        }
        initialized=SUCCEEDED(RoInitialize(RO_INIT_SINGLETHREADED));
        try{Watch(inWatcher,Midi::MidiInPort::GetDeviceSelector());}catch(winrt::hresult_error const&){}
        try{Watch(outWatcher,Midi::MidiOutPort::GetDeviceSelector());}catch(winrt::hresult_error const&){}
    }
    void Append(HMENU menu,UINT flags,const wstring& title,CommandEntry entry) {
        commands.push_back(entry);
        AppendMenuW(menu,MF_STRING|flags,FirstCommand+commands.size()-1,title.c_str());
    }
    void Menu(HMENU parent) {
        commands.clear();
        HMENU menu=CreatePopupMenu(), src=CreatePopupMenu(), steps=CreatePopupMenu();
        Append(menu,enabled?MF_CHECKED:0,L"启用 MIDI 合并输入",{CommandEntry::Enable,{}});
        const auto status=!enabled?L"GLM 继续使用原来的 MIDI 输入":output? (outputName==BusA?L"GLM 输入请选择 GLM Tray MIDI (B)":L"GLM 输入请选择 GLM Tray MIDI"):outputProblem.c_str();
        AppendMenuW(menu,MF_GRAYED,0,status);
        std::set<wstring> names;
        for(auto& d:Inputs()) names.insert(d.name);
        for(auto const& selection:selected) names.insert(selection.first);
        for(auto& name:names){
            const auto it=selected.find(name);
            const auto issue=problems.find(name);
            const auto title=MenuText(name)+(issue==problems.end()?L"":L" · "+issue->second);
            Append(src,it!=selected.end()?MF_CHECKED:0,title,{CommandEntry::Select,name});
            if(it!=selected.end()) Append(steps,it->second==2?MF_CHECKED:0,MenuText(name),{CommandEntry::Steps,name});
        }
        if(names.empty())AppendMenuW(src,MF_GRAYED,0,L"未发现设备");
        if(selected.empty())AppendMenuW(steps,MF_GRAYED,0,L"请先选择旋钮所在的输入");
        AppendMenuW(menu,MF_POPUP,reinterpret_cast<UINT_PTR>(src),L"输入设备（可多选）");
        AppendMenuW(menu,MF_POPUP,reinterpret_cast<UINT_PTR>(steps),L"旋钮步进补零（通道 1，CC21/22）");
        Append(menu,0,L"重新连接设备",{CommandEntry::Refresh,{}});
        AppendMenuW(parent,MF_POPUP,reinterpret_cast<UINT_PTR>(menu),L"MIDI 控制器");
    }
    bool Act(UINT command) {
        if(command<FirstCommand || command-FirstCommand>=commands.size())return false;
        auto entry=commands[command-FirstCommand];
        if(entry.kind==CommandEntry::Enable){
            if(!WriteSetting(L"",L"Enabled",!enabled))return true;
            enabled=!enabled; SetWatchers(enabled);
        }else if(entry.kind!=CommandEntry::Refresh){
            DWORD old=selected.count(entry.name)?selected.at(entry.name):0, next=entry.kind==CommandEntry::Select?(old?0:1):(old==2?1:2);
            if(!WriteSetting(L"\\Inputs",entry.name,next))return true;
            if(next)selected[entry.name]=next;else selected.erase(entry.name);
        }
        Refresh(); return true;
    }
    void Data(HMIDIIN from,DWORD raw) {
        auto it=open.find(from);
        if(!output || it==open.end())return;
        uint8_t status=static_cast<uint8_t>(raw),key=static_cast<uint8_t>(raw>>8),val=static_cast<uint8_t>(raw>>16),values[2]{};
        auto count=GLMControlMessages(status,key,val,selected.at(it->second)==2,values);
        for(unsigned i=0;i<count;++i)
            midiOutShortMsg(output,static_cast<DWORD>(status)|(static_cast<DWORD>(key)<<8)|(static_cast<DWORD>(values[i])<<16));
    }
};
MidiRouter::MidiRouter():p(std::make_unique<Impl>()){}
MidiRouter::~MidiRouter(){Stop();}
void MidiRouter::Stop(){if(!p->window)return;p->SetWatchers(false);p->ClosePorts();KillTimer(p->window,RefreshTimer);p->window=nullptr;}
void MidiRouter::Start(HWND w){p->window=w;p->Read();if(p->enabled){p->SetWatchers(true);p->Refresh();}}
void MidiRouter::AddMenu(HMENU menu){p->Menu(menu);}
bool MidiRouter::Command(UINT id){return p->Act(id);}
bool MidiRouter::Message(UINT msg,WPARAM wp,LPARAM lp){
    if(msg==MM_MIM_DATA || msg==MM_MIM_MOREDATA){p->Data(reinterpret_cast<HMIDIIN>(wp),static_cast<DWORD>(lp));return true;}
    if(msg==Topology || (msg==WM_DEVICECHANGE && wp==DBT_DEVNODES_CHANGED)){
        if(p->enabled)SetTimer(p->window,RefreshTimer,350,nullptr);
        return true;
    }
    if(msg==WM_TIMER && wp==RefreshTimer){KillTimer(p->window,RefreshTimer);p->Refresh();return true;}
    return false;
}
