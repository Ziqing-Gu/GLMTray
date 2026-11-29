#import "MIDIRouter.h"
#import <CoreMIDI/CoreMIDI.h>
#import "../midi/control.h"

static NSString *Text(NSString *en, NSString *zh) {
    return [NSLocale.preferredLanguages.firstObject hasPrefix:@"zh"] ? zh : en;
}
static NSString *Property(MIDIObjectRef object, CFStringRef key) {
    CFStringRef value = NULL;
    if (MIDIObjectGetStringProperty(object,key,&value) != noErr || !value) return @"";
    return CFBridgingRelease(value);
}
static NSString *Name(MIDIEndpointRef endpoint) {
    NSString *name = Property(endpoint,kMIDIPropertyDisplayName);
    return name.length ? name : Property(endpoint,kMIDIPropertyName);
}
static BOOL Online(MIDIEndpointRef endpoint) {
    SInt32 offline=0;
    return MIDIObjectGetIntegerProperty(endpoint,kMIDIPropertyOffline,&offline)!=noErr || !offline;
}
static NSString *const VirtualName=@"GLM Tray MIDI";
static NSString *const BusName=@"GLM Tray Bus";

@implementation GLMMIDIRouter {
    NSUserDefaults *_defaults;
    NSMenu *_menu;
    NSMutableDictionary<NSString *,NSNumber *> *_modes;
    NSMutableDictionary<NSString *,NSNumber *> *_connected;
    NSMutableDictionary<NSNumber *,NSString *> *_tokens;
    NSMutableDictionary<NSString *,NSNumber *> *_sourceTokens;
    NSUInteger _serial, _generation;
    MIDIClientRef _client;
    MIDIPortRef _in, _out;
    MIDIEndpointRef _virtual, _bus;
    BOOL _enabled, _refreshPending;
    OSStatus _error;
}
@synthesize enabled=_enabled,menu=_menu;
- (instancetype)initWithDefaults:(NSUserDefaults *)defaults {
    if ((self=[super init])) {
        _defaults=defaults;
        _modes=[NSMutableDictionary new];
        NSDictionary *saved=[defaults dictionaryForKey:@"MIDISources"];
        for (NSString *name in saved) {
            id value=saved[name];
            if([name isKindOfClass:NSString.class] && [value isKindOfClass:NSNumber.class] &&
               ([value integerValue]==1 || [value integerValue]==2)) _modes[name]=value;
        }
        _connected=[NSMutableDictionary new]; _tokens=[NSMutableDictionary new]; _sourceTokens=[NSMutableDictionary new];
        _menu=[[NSMenu alloc] initWithTitle:Text(@"MIDI controllers",@"MIDI 控制器")];
        _menu.delegate=self; _menu.autoenablesItems=NO;
        _enabled=[defaults boolForKey:@"MIDIEnabled"];
        if (_enabled) [self start];
    }
    return self;
}
- (void)setEnabled:(BOOL)value {
    _enabled=value; [_defaults setBool:value forKey:@"MIDIEnabled"];
    if(value){if(!_client)[self start];} else [self stop];
}
- (void)setMode:(NSInteger)mode forSource:(NSString *)name {
    if(!name.length || mode<0 || mode>2)return;
    if(mode) _modes[name]=@(mode); else [_modes removeObjectForKey:name];
    [_defaults setObject:_modes forKey:@"MIDISources"]; [self refresh];
}
- (void)forward:(UInt32)word token:(NSNumber *)token {
    NSString *name=_tokens[token];
    if(!name || !_enabled || !_client)return;
    const uint8_t status=(uint8_t)(word>>16), key=(uint8_t)(word>>8), val=(uint8_t)word;
    uint8_t values[2];
    unsigned count=GLMControlMessages(status,key,val,_modes[name].integerValue==2,values);
    if(!count)return;
    UInt32 messages[2];
    for(unsigned i=0;i<count;i++) messages[i]=(word & 0xffffff00u)|values[i];
    MIDIEventList list;
    MIDIEventPacket *p=MIDIEventListInit(&list,kMIDIProtocol_1_0);
    if(!MIDIEventListAdd(&list,sizeof list,p,0,count,messages))return;
    BOOL sent = _virtual && MIDIReceivedEventList(_virtual, &list) == noErr;
    if (_out && _bus && MIDISendEventList(_out, _bus, &list) == noErr) sent = YES;
    if (sent && _onControlForwarded) _onControlForwarded();
}
- (void)requestRefresh {
    if(_refreshPending || !_client || !_enabled || (!_modes.count && !_connected.count))return;
    _refreshPending=YES;
    NSUInteger generation=_generation;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,150*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
        if(self->_generation!=generation)return;
        self->_refreshPending=NO; [self refresh];
    });
}
- (void)start {
    __weak GLMMIDIRouter *weakSelf=self;
    _error=MIDIClientCreateWithBlock(CFSTR("GLM Tray routing"),&_client,^(const MIDINotification *n){
        if (n->messageID == kMIDIMsgPropertyChanged) {
            CFStringRef key = ((const MIDIObjectPropertyChangeNotification *)n)->propertyName;
            if (!key || !(CFEqual(key, kMIDIPropertyName) || CFEqual(key, kMIDIPropertyDisplayName) ||
                          CFEqual(key, kMIDIPropertyOffline))) return;
        }
        if(n->messageID==kMIDIMsgObjectAdded || n->messageID==kMIDIMsgObjectRemoved ||
           n->messageID==kMIDIMsgSetupChanged || n->messageID==kMIDIMsgPropertyChanged)
            dispatch_async(dispatch_get_main_queue(),^{[weakSelf requestRefresh];});
    });
    if(_error==noErr) _error=MIDISourceCreateWithProtocol(_client,(__bridge CFStringRef)VirtualName,kMIDIProtocol_1_0,&_virtual);
    if(_error==noErr){
        SInt32 saved=(SInt32)[_defaults integerForKey:@"MIDIVirtualUniqueID"];
        if(saved) MIDIObjectSetIntegerProperty(_virtual,kMIDIPropertyUniqueID,saved);
        SInt32 actual=0;
        if(MIDIObjectGetIntegerProperty(_virtual,kMIDIPropertyUniqueID,&actual)==noErr)
            [_defaults setInteger:actual forKey:@"MIDIVirtualUniqueID"];
        _error=MIDIOutputPortCreate(_client,CFSTR("GLM Tray persistent bus"),&_out);
    }
    if(_error==noErr) _error=MIDIInputPortCreateWithProtocol(_client,CFSTR("Selected controls"),kMIDIProtocol_1_0,&_in,
        ^(const MIDIEventList *list,void *context) {
            const uintptr_t serial=(uintptr_t)context;
            const MIDIEventPacket *p=&list->packet[0];
            static const unsigned lengths[16]={1,1,1,2,2,4,1,1,2,2,2,3,3,4,4,4};
            for(UInt32 n=0;n<list->numPackets;n++,p=MIDIEventPacketNext(p)){
                for(UInt32 j=0;j<p->wordCount;){
                    UInt32 word=p->words[j]; unsigned type=word>>28, size=lengths[type];
                    if(size>p->wordCount-j)break;
                    unsigned kind=(word>>20)&15;
                    if(type==2 && (kind==8 || kind==9 || kind==11))
                        dispatch_async(dispatch_get_main_queue(),^{[weakSelf forward:word token:@(serial)];});
                    j+=size;
                }
            }
        });
    if(_error!=noErr){[self stop];return;}
    [self refresh];
}
- (NSDictionary<NSString *,NSArray<NSNumber *> *> *)devices {
    NSMutableDictionary *found=[NSMutableDictionary new];
    for(ItemCount i=0;i<MIDIGetNumberOfSources();i++){
        MIDIEndpointRef ep=MIDIGetSource(i);
        if(!ep || ep==_virtual || !Online(ep))continue;
        NSString *name=Name(ep), *shortName=Property(ep,kMIDIPropertyName);
        if(!name.length || [shortName isEqual:VirtualName] || [shortName isEqual:BusName] ||
           [name isEqual:VirtualName] || [name isEqual:BusName]) continue;
        NSMutableArray *group=found[name]; if(!group){group=[NSMutableArray new];found[name]=group;}
        [group addObject:@(ep)];
    }
    return found;
}
- (void)refreshBus {
    _bus=0;
    for(ItemCount i=0;i<MIDIGetNumberOfDestinations();i++){
        MIDIEndpointRef dest=MIDIGetDestination(i);
        if(dest && Online(dest) && [Property(dest,kMIDIPropertyName) isEqual:BusName]){
            if (_bus) {_bus=0;break;}
            _bus=dest;
        }
    }
}
- (void)refresh {
    if(!_client || !_enabled || !_in)return;
    [self refreshBus];
    NSDictionary<NSString *,NSArray<NSNumber *> *> *found = _modes.count ? [self devices] : @{};
    for(NSString *name in _connected.allKeys){
        NSArray *matches=found[name];
        if(!_modes[name] || matches.count!=1 || ![_connected[name] isEqual:matches.firstObject]){
            MIDIPortDisconnectSource(_in,_connected[name].unsignedIntValue);
            [_tokens removeObjectForKey:_sourceTokens[name]];[_sourceTokens removeObjectForKey:name];
            [_connected removeObjectForKey:name];
        }
    }
    for(NSString *name in _modes){
        NSArray<NSNumber *> *matches=found[name];
        if(_connected[name] || matches.count!=1)continue;
        NSNumber *ep=matches.firstObject; NSUInteger serial=++_serial;
        if(MIDIPortConnectSource(_in,ep.unsignedIntValue,(void *)(uintptr_t)serial)==noErr){
            _connected[name]=ep;_tokens[@(serial)]=name;_sourceTokens[name]=@(serial);
        }
    }
}
- (NSMenuItem *)add:(NSString *)title menu:(NSMenu *)menu action:(SEL)action source:(NSString *)name checked:(BOOL)checked {
    NSMenuItem *item=[menu addItemWithTitle:title action:action keyEquivalent:@""];
    item.target=self;item.representedObject=name;item.enabled=(action!=NULL);item.state=checked?NSControlStateValueOn:NSControlStateValueOff;
    return item;
}
- (void)menuNeedsUpdate:(NSMenu *)menu {
    // Without selected sources, discover devices on opening the menu instead of on every OS notification.
    if (_enabled && _client && !_modes.count) [self refreshBus];
    [menu removeAllItems];
    [self add:Text(@"Enable MIDI routing",@"启用 MIDI 合并输入") menu:menu action:@selector(toggle:) source:nil checked:_enabled];
    NSString *status=!_enabled?Text(@"GLM uses its current MIDI input",@"GLM 使用原来的 MIDI 输入"):
        !_client?[NSString stringWithFormat:Text(@"Core MIDI unavailable (%d)",@"Core MIDI 不可用（%d）"),(int)_error]:
        _bus?Text(@"GLM input: GLM Tray MIDI or the persistent GLM Tray Bus",@"GLM 输入选 GLM Tray MIDI 或常驻的 GLM Tray Bus"):
             Text(@"GLM input: GLM Tray MIDI",@"GLM 输入选 GLM Tray MIDI");
    [self add:status menu:menu action:NULL source:nil checked:NO];
    NSMenu *inputs=[[NSMenu alloc] initWithTitle:Text(@"Input devices (select multiple)",@"输入设备（可多选）")];
    NSMenu *steps=[[NSMenu alloc] initWithTitle:Text(@"Encoder pulses (Ch 1, CC21/22)",@"旋钮步进补零（通道 1，CC21/22）")];
    inputs.autoenablesItems=NO;steps.autoenablesItems=NO;
    NSDictionary *found=_enabled && _client?[self devices]:@{};
    NSMutableSet *names=[NSMutableSet setWithArray:found.allKeys];[names addObjectsFromArray:_modes.allKeys];
    for(NSString *name in [names.allObjects sortedArrayUsingSelector:@selector(localizedStandardCompare:)]){
        NSString *title=name;
        if(_enabled && _modes[name] && !_connected[name])title=[name stringByAppendingString:Text(@" · waiting or duplicate name",@" · 等待连接或重名")];
        [self add:title menu:inputs action:@selector(selectInput:) source:name checked:_modes[name]!=nil];
        if(_modes[name])[self add:name menu:steps action:@selector(toggleSteps:) source:name checked:_modes[name].integerValue==2];
    }
    if(!names.count)[self add:Text(@"Enable routing and connect a controller",@"启用合并输入并连接控制器") menu:inputs action:NULL source:nil checked:NO];
    if(!_modes.count)[self add:Text(@"Select the encoder input first",@"请先选择旋钮所在的输入") menu:steps action:NULL source:nil checked:NO];
    for(NSMenu *sub in @[inputs,steps]){
        NSMenuItem *i=[menu addItemWithTitle:sub.title action:NULL keyEquivalent:@""];i.submenu=sub;i.enabled=YES;
    }
    [self add:Text(@"Reconnect devices",@"重新连接设备") menu:menu action:@selector(reconnect:) source:nil checked:NO];
}
- (void)toggle:(id)sender {self.enabled=!_enabled;}
- (void)selectInput:(NSMenuItem *)item {NSString *n=item.representedObject;[self setMode:_modes[n]?0:1 forSource:n];}
- (void)toggleSteps:(NSMenuItem *)item {NSString *n=item.representedObject;[self setMode:_modes[n].integerValue==2?1:2 forSource:n];}
- (void)reconnect:(id)sender {if(_enabled){if(_client)[self refresh];else [self start];}}
- (void)stop {
    _generation++;_refreshPending=NO;
    [_tokens removeAllObjects];[_sourceTokens removeAllObjects];[_connected removeAllObjects];
    if (_in) MIDIPortDispose(_in);
    if (_out) MIDIPortDispose(_out);
    if (_virtual) MIDIEndpointDispose(_virtual);
    if (_client) MIDIClientDispose(_client);
    _client=0;_in=0;_out=0;_virtual=0;_bus=0;
}
@end
