#import <AppKit/AppKit.h>
#import <CoreMIDI/CoreMIDI.h>
#import "../MIDIRouter.h"

static NSMutableArray *checks, *messages;
static void Check(BOOL ok, NSString *label) {
    if(!ok){NSLog(@"FAILED: %@; messages %@", label, messages); exit(1);}
    [checks addObject:label]; NSLog(@"PASS %@",label);
}
static void Spin(double sec) { [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:sec]]; }
static MIDIEndpointRef Find(NSString *name) {
    for(ItemCount i=0;i<MIDIGetNumberOfSources();i++){
        MIDIEndpointRef ep=MIDIGetSource(i); CFStringRef value=NULL;
        if(MIDIObjectGetStringProperty(ep,kMIDIPropertyName,&value)==noErr && value){
            BOOL match=[name isEqual:(__bridge NSString *)value]; CFRelease(value);
            if(match)return ep;
        }
    }
    return 0;
}
static NSString *Display(MIDIEndpointRef ep) {
    CFStringRef text=NULL;
    if(MIDIObjectGetStringProperty(ep,kMIDIPropertyDisplayName,&text)!=noErr || !text)
        MIDIObjectGetStringProperty(ep,kMIDIPropertyName,&text);
    return CFBridgingRelease(text);
}
static void Send(MIDIEndpointRef ep,UInt32 word) {
    MIDIEventList list;
    MIDIEventPacket *p=MIDIEventListInit(&list,kMIDIProtocol_1_0);
    if(!MIDIEventListAdd(&list,sizeof list,p,0,1,&word) || MIDIReceivedEventList(ep,&list)!=noErr) exit(2);
}
static void Expect(NSArray *expected,NSString *label){
    Spin(0.35);Check([messages isEqual:expected],label);[messages removeAllObjects];
}
int main(int argc,const char **argv){
    @autoreleasepool {
        if(argc!=2)return 2;
        checks=[NSMutableArray new]; messages=[NSMutableArray new];
        NSString *domain=@"org.qingaudio.GLMTray.TestMIDI";
        NSUserDefaults *defaults=[[NSUserDefaults alloc] initWithSuiteName:domain];
        [defaults removePersistentDomainForName:domain];
        MIDIClientRef fixture=0;MIDIPortRef monitor=0;MIDIEndpointRef encoder=0,deck=0;
        Check(MIDIClientCreateWithBlock(CFSTR("GLM MIDI test rig"),&fixture,^(const MIDINotification *n){})==noErr,@"Core MIDI session opened");
        Check(MIDISourceCreateWithProtocol(fixture,CFSTR("Test Encoder"),kMIDIProtocol_1_0,&encoder)==noErr &&
              MIDISourceCreateWithProtocol(fixture,CFSTR("Test Stream Deck"),kMIDIProtocol_1_0,&deck)==noErr,@"Two real Core MIDI virtual inputs created");
        GLMMIDIRouter *router=[[GLMMIDIRouter alloc] initWithDefaults:defaults];
        __block NSUInteger controlCount=0;
        router.onControlForwarded=^{ controlCount++; };
        Check(!router.enabled && !Find(@"GLM Tray MIDI"),@"Default installation leaves MIDI routing off");
        router.enabled=YES;
        [router setMode:2 forSource:Display(encoder)];[router setMode:1 forSource:Display(deck)];
        MIDIEndpointRef merged=Find(@"GLM Tray MIDI");
        Check(merged!=0,@"GLM-facing virtual source available");
        SInt32 uid=0;MIDIObjectGetIntegerProperty(merged,kMIDIPropertyUniqueID,&uid);
        Check(MIDIInputPortCreateWithProtocol(fixture,CFSTR("Test receiver"),kMIDIProtocol_1_0,&monitor,
            ^(const MIDIEventList *list,void *context){
                const MIDIEventPacket *p=&list->packet[0];
                for(UInt32 n=0;n<list->numPackets;n++,p=MIDIEventPacketNext(p))
                    for(UInt32 j=0;j<p->wordCount;j++){UInt32 word=p->words[j];
                        if ((word >> 28) == 2) dispatch_async(dispatch_get_main_queue(),^{[messages addObject:@(word)];});}
            })==noErr && MIDIPortConnectSource(monitor,merged,NULL)==noErr,@"Independent receiver connects to the merged input");
        Spin(0.4);
        Check(controlCount==0,@"Opening MIDI devices does not extend the panel timer");
        Send(encoder,0x20b0167f);Send(encoder,0x20b0167f);
        Expect(@[@0x20b0167f,@0x20b01600,@0x20b0167f,@0x20b01600],@"Two repeated knob detents become two complete CC22 pulses");
        Check(controlCount==2,@"Each forwarded detent reports one adjustment to the panel controller");
        Send(encoder,0x20b0157f);Expect(@[@0x20b0157f,@0x20b01500],@"Opposite direction retains CC21");
        Send(deck,0x20b0167f);Expect(@[@0x20b0167f],@"Stream Deck passes unchanged through the same GLM input");
        Send(encoder,0x20b01440);Send(encoder,0x20b1167f);Send(encoder,0x2090197f);
        Expect(@[@0x20b01440,@0x20b1167f,@0x2090197f],@"Absolute level, other channels and notes pass unchanged");
        MIDIEndpointDispose(deck);Spin(0.5);
        Check(MIDISourceCreateWithProtocol(fixture,CFSTR("Test Stream Deck"),kMIDIProtocol_1_0,&deck)==noErr,@"Stream Deck reappears after GLM attached");
        Spin(0.8);Expect(@[],@"Reconnection emits no synthetic level or mute");
        Send(deck,0x20b01a7f);Expect(@[@0x20b01a7f],@"Late device rejoins without reselecting the GLM input");
        MIDIPortDisconnectSource(monitor,merged);[router stop];Spin(0.4);
        router=[[GLMMIDIRouter alloc] initWithDefaults:defaults];merged=Find(@"GLM Tray MIDI");SInt32 restored=0;
        if(merged)MIDIObjectGetIntegerProperty(merged,kMIDIPropertyUniqueID,&restored);
        Check(router.enabled && uid && restored==uid,@"Virtual source retains its Core MIDI unique ID across helper restarts");
        Check(MIDIPortConnectSource(monitor,merged,NULL)==noErr,@"Receiver reattaches after helper restart");
        Send(encoder,0x20b0157f);Expect(@[@0x20b0157f,@0x20b01500],@"Per-input knob option survives restart");
        router.enabled=NO;Spin(0.3);Check(!Find(@"GLM Tray MIDI"),@"Disabling the router releases its virtual source");
        MIDIClientDispose(fixture);
        NSData *data=[NSJSONSerialization dataWithJSONObject:checks options:0 error:NULL];
        return [data writeToFile:@(argv[1]) atomically:YES]?0:1;
    }
}
