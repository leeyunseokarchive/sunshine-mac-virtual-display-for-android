// smvd-display: one virtual display for a Sunshine session on macOS.
//
//   smvd-display run --width W --height H [--hz N] [--client NAME] [--watch-pid PID]
//       Creates a virtual display for the client's screen with a comfortable text size, makes it the only
//       active display, and keeps it until SIGTERM/SIGINT/SIGHUP. Then the Mac's own displays come back where
//       they were and the virtual display goes away. If Sunshine (or --watch-pid) disappears, it runs off.sh
//       itself, because Sunshine can no longer run its "undo" command.
//       System Settings > Displays offers three sizes (larger text / default / more space).
//   smvd-display remember  save the size in use for this client and screen size (sizes.json); off.sh runs it
//                          so the next session starts with it
//   smvd-display restore   turn the Mac's displays back on from the saved state (after a crash)
//   smvd-display lock      lock the screen (same as Ctrl+Cmd+Q)
//   smvd-display list      show displays
//
// The CGVirtualDisplay part is based on vdisplay by Andrew Coulson (MIT), https://github.com/andrewcoul/vdisplay
// CGVirtualDisplay, CGSConfigureDisplayEnabled and SACLockScreenImmediate are private macOS APIs.
//
// SPDX-License-Identifier: MIT

#import <AppKit/AppKit.h>
#include <math.h>
#import <CoreGraphics/CoreGraphics.h>
#import <IOKit/pwr_mgt/IOPMLib.h>
#include <dlfcn.h>
#include <errno.h>
#include <signal.h>

extern CGError CGSConfigureDisplayEnabled(CGDisplayConfigRef config, CGDirectDisplayID display, bool enabled);

@class CGVirtualDisplay;
@interface CGVirtualDisplayDescriptor : NSObject
@property (retain, nonatomic) dispatch_queue_t queue;
@property (retain, nonatomic) NSString *name;
@property (nonatomic) unsigned int maxPixelsWide;
@property (nonatomic) unsigned int maxPixelsHigh;
@property (nonatomic) CGSize sizeInMillimeters;
@property (nonatomic) unsigned int serialNum;
@property (nonatomic) unsigned int productID;
@property (nonatomic) unsigned int vendorID;
@property (copy, nonatomic) void (^terminationHandler)(id, CGVirtualDisplay *);
@end
@interface CGVirtualDisplayMode : NSObject
- (instancetype)initWithWidth:(unsigned int)width height:(unsigned int)height refreshRate:(double)refreshRate;
@end
@interface CGVirtualDisplaySettings : NSObject
@property (retain, nonatomic) NSArray<CGVirtualDisplayMode *> *modes;
@property (nonatomic) unsigned int hiDPI;
@end
@interface CGVirtualDisplay : NSObject
@property (readonly, nonatomic) unsigned int displayID;
- (instancetype)initWithDescriptor:(CGVirtualDisplayDescriptor *)descriptor;
- (BOOL)applySettings:(CGVirtualDisplaySettings *)settings;
@end

static NSString *gDir;                         // folder of this binary: state files and off.sh live here
static CGVirtualDisplay *gDisplay;
static NSArray<NSDictionary *> *gSaved;        // physical displays: id, x, y
static BOOL gClosing;

static void say(NSString *fmt, ...) {
    va_list ap; va_start(ap, fmt);
    NSString *msg = [[NSString alloc] initWithFormat:fmt arguments:ap]; va_end(ap);
    NSDateFormatter *f = [NSDateFormatter new]; f.dateFormat = @"yyyy-MM-dd HH:mm:ss";
    printf("[%s] display: %s\n", [f stringFromDate:[NSDate date]].UTF8String, msg.UTF8String); fflush(stdout);
}
static NSString *path(NSString *name) { return [gDir stringByAppendingPathComponent:name]; }

static BOOL inList(CGDirectDisplayID d, BOOL activeOnly) {
    CGDirectDisplayID ids[32]; uint32_t n = 0;
    if (activeOnly) CGGetActiveDisplayList(32, ids, &n); else CGGetOnlineDisplayList(32, ids, &n);
    for (uint32_t i = 0; i < n; i++) if (ids[i] == d) return YES;
    return NO;
}

static void list(void) {
    CGDirectDisplayID ids[32]; uint32_t n = 0; CGGetOnlineDisplayList(32, ids, &n);
    for (uint32_t i = 0; i < n; i++) {
        CGDirectDisplayID d = ids[i]; CGDisplayModeRef m = CGDisplayCopyDisplayMode(d); CGRect b = CGDisplayBounds(d);
        printf("  id=%u %s%s%s %zux%zu (pixels %zux%zu) at %.0f,%.0f\n", d, CGDisplayIsBuiltin(d) ? "built-in" : "external",
               inList(d, YES) ? "" : " [off]", CGDisplayIsMain(d) ? " [main]" : "",
               m ? CGDisplayModeGetWidth(m) : 0, m ? CGDisplayModeGetHeight(m) : 0,
               m ? CGDisplayModeGetPixelWidth(m) : 0, m ? CGDisplayModeGetPixelHeight(m) : 0, b.origin.x, b.origin.y);
        if (m) CGDisplayModeRelease(m);
    }
}

static CGError setEnabled(CGDirectDisplayID d, bool on) {
    CGDisplayConfigRef cfg;
    if (CGBeginDisplayConfiguration(&cfg) != kCGErrorSuccess) return kCGErrorFailure;
    CGSConfigureDisplayEnabled(cfg, d, on);
    return CGCompleteDisplayConfiguration(cfg, kCGConfigureForSession);
}

// Turn the saved physical displays back on and put them back where they were (the main one sits at 0,0).
static void bringBack(NSArray<NSDictionary *> *saved) {
    for (NSDictionary *s in saved) {
        CGDirectDisplayID d = [s[@"id"] unsignedIntValue];
        if (!inList(d, YES)) say(@"turning display %u back on: %@", d, setEnabled(d, true) == kCGErrorSuccess ? @"ok" : @"failed");
    }
    for (int i = 0; i < 30; i++) {
        BOOL all = YES; for (NSDictionary *s in saved) if (!inList([s[@"id"] unsignedIntValue], YES)) all = NO;
        if (all) break; usleep(100000);
    }
    if (saved.count) {
        CGDisplayConfigRef cfg; CGBeginDisplayConfiguration(&cfg);
        for (NSDictionary *s in saved) {
            CGDirectDisplayID d = [s[@"id"] unsignedIntValue];
            if (inList(d, YES)) CGConfigureDisplayOrigin(cfg, d, [s[@"x"] intValue], [s[@"y"] intValue]);
        }
        say(@"layout restore: %@", CGCompleteDisplayConfiguration(cfg, kCGConfigureForSession) == kCGErrorSuccess ? @"ok" : @"failed");
    }
    [[NSFileManager defaultManager] removeItemAtPath:path(@"saved-displays.json") error:nil];
}

static int restore(void) {
    NSData *j = [NSData dataWithContentsOfFile:path(@"saved-displays.json")];
    NSArray *saved = j ? [NSJSONSerialization JSONObjectWithData:j options:0 error:nil] : nil;
    if (!saved.count) { say(@"restore: nothing saved"); return 0; }
    bringBack(saved);
    return 0;
}

static NSDictionary *readSizes(void) {
    NSData *j = [NSData dataWithContentsOfFile:path(@"sizes.json")];
    id d = j ? [NSJSONSerialization JSONObjectWithData:j options:0 error:nil] : nil;
    return [d isKindOfClass:NSDictionary.class] ? d : @{};
}

// Save the size the virtual display uses now (maybe picked in System Settings) for this client's next session.
// Runs as its own process: the long-running helper's view of the display mode is not updated by macOS.
static int remember(void) {
    NSString *key = [NSString stringWithContentsOfFile:path(@"session") encoding:NSUTF8StringEncoding error:nil];
    CGDirectDisplayID ids[32]; uint32_t n = 0; CGGetActiveDisplayList(32, ids, &n);
    for (uint32_t i = 0; key && i < n; i++) {
        if (CGDisplayVendorNumber(ids[i]) != 0x534D || CGDisplayModelNumber(ids[i]) != 0x5644) continue;
        CGDisplayModeRef m = CGDisplayCopyDisplayMode(ids[i]); if (!m) break;
        NSMutableDictionary *sizes = [readSizes() mutableCopy];
        sizes[key] = [NSString stringWithFormat:@"%zux%zu", CGDisplayModeGetWidth(m), CGDisplayModeGetHeight(m)];
        CGDisplayModeRelease(m);
        [[NSJSONSerialization dataWithJSONObject:sizes options:NSJSONWritingPrettyPrinted error:nil] writeToFile:path(@"sizes.json") atomically:YES];
        say(@"remembered %@ for %@", sizes[key], key);
        return 0;
    }
    return 1;
}

static int lockScreen(void) {
    void *h = dlopen("/System/Library/PrivateFrameworks/login.framework/login", RTLD_LAZY);
    int (*lock)(void) = h ? (int (*)(void))dlsym(h, "SACLockScreenImmediate") : NULL;
    if (!lock) { say(@"lock: not available on this macOS"); return 1; }
    return lock() == 0 ? 0 : 1;
}

static void teardownAndExit(void) {
    if (gClosing) return;
    gClosing = YES;
    IOPMAssertionID act = 0;   // macOS delays display changes while screens sleep, so wake them first
    IOPMAssertionDeclareUserActivity(CFSTR("smvd-display teardown"), kIOPMUserActiveLocal, &act);
    say(@"stopping");
    bringBack(gSaved);
    [[NSFileManager defaultManager] removeItemAtPath:path(@"ready") error:nil];
    say(@"stopped");
    exit(0);   // the virtual display goes away with the process
}

// Sunshine gone mid-session: run the normal session end (off.sh), which stops this process.
static void watch(pid_t pid) {
    if (pid <= 0) {
        NSArray *apps = [NSRunningApplication runningApplicationsWithBundleIdentifier:@"dev.lizardbyte.app.Sunshine"];
        pid = apps.count ? ((NSRunningApplication *)apps.firstObject).processIdentifier : 0;
    }
    if (pid <= 0) { say(@"Sunshine not found, not watching it"); return; }
    dispatch_source_t t = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
    dispatch_source_set_timer(t, dispatch_time(DISPATCH_TIME_NOW, 5 * NSEC_PER_SEC), 5 * NSEC_PER_SEC, NSEC_PER_SEC);
    __block int misses = 0;
    dispatch_source_set_event_handler(t, ^{
        if (kill(pid, 0) == 0 || errno != ESRCH) { misses = 0; return; }
        if (++misses < 2) return;   // gone for about 10 s
        dispatch_source_cancel(t);
        say(@"Sunshine (pid %d) is gone, running off.sh", pid);
        NSTask *task = [NSTask new];
        task.executableURL = [NSURL fileURLWithPath:@"/bin/zsh"];
        task.arguments = @[path(@"off.sh")];
        if (![task launchAndReturnError:nil]) teardownAndExit();
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 30 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{ teardownAndExit(); });
    });
    dispatch_resume(t); CFBridgingRetain(t);
}

static CGDisplayModeRef findMode(CGDirectDisplayID d, size_t w, size_t h, size_t pw) {
    NSDictionary *opts = @{(__bridge NSString *)kCGDisplayShowDuplicateLowResolutionModes: @YES};
    CFArrayRef modes = CGDisplayCopyAllDisplayModes(d, (__bridge CFDictionaryRef)opts);
    CGDisplayModeRef found = NULL;
    for (CFIndex i = 0; modes && i < CFArrayGetCount(modes) && !found; i++) {
        CGDisplayModeRef m = (CGDisplayModeRef)CFArrayGetValueAtIndex(modes, i);
        if (CGDisplayModeGetWidth(m) == w && CGDisplayModeGetHeight(m) == h && CGDisplayModeGetPixelWidth(m) == pw)
            found = CGDisplayModeRetain(m);
    }
    if (modes) CFRelease(modes);
    return found;
}

// Desktop size for the client, chosen by how big text looks, without asking the user anything.
// Sunshine only tells us the client's pixels, so the screen shape tells us what kind of device it is:
//   tall/wide (>= 1.85:1)  bar phone, Flip, cover screen  ~400-500 ppi, held at ~30 cm  -> 2x
//   near-square (< 1.45:1) foldable inner screen           ~370-420 ppi, held at ~30 cm  -> 2x
//   in between              tablet (16:10, 3:2)             ~240-280 ppi, held at ~40 cm  -> 1.6x
// Those scales put text at about the angle a MacBook shows it from 50 cm (127 pt/inch).
// Checked on a Galaxy Z Fold8: 7.6", 403 ppi -> 2x -> 1224x924.
// size: 0 = default, -1 = larger text (x1.25), +1 = more space (/1.25). The short side keeps at least 640
// points (macOS dialogs need the room). Under 2000 px or over 3200 px on the long side (monitors, TVs):
// native size, no Retina.
static BOOL desktopSize(unsigned w, unsigned h, int size, unsigned *lw, unsigned *lh) {
    *lw = w; *lh = h;
    double longSide = w > h ? w : h, shortSide = w < h ? w : h, aspect = longSide / shortSide;
    if (longSide < 2000 || longSide > 3200) return NO;
    double s = (aspect >= 1.85 || aspect < 1.45) ? 2.0 : 1.6;
    if (size < 0) s *= 1.25; else if (size > 0) s /= 1.25;
    if (shortSide / s < 640) s = shortSide / 640;
    if (s < 1.1) return NO;
    *lw = (unsigned)(w / s / 2 + 0.5) * 2;
    *lh = (unsigned)((double)h * *lw / w / 2 + 0.5) * 2;
    return YES;
}

static int run(unsigned w, unsigned h, double hz, NSString *client, pid_t watchPid) {
    // The three sizes offered (larger text, default, more space), and the one to start with: the size this
    // client last used at this screen size, else the default. macOS renders Retina sizes at 2x and Sunshine
    // scales the picture to the client.
    unsigned lws[3], lhs[3]; BOOL retina = NO;
    for (int i = 0; i < 3; i++) retina = desktopSize(w, h, i - 1, &lws[i], &lhs[i]);
    NSString *key = [NSString stringWithFormat:@"%@ %ux%u", client, w, h];
    [key writeToFile:path(@"session") atomically:YES encoding:NSUTF8StringEncoding error:nil];   // for "remember"
    NSString *last = readSizes()[key];
    unsigned lw = lws[1], lh = lhs[1];
    for (int i = 0; i < 3; i++) if ([last isEqualToString:[NSString stringWithFormat:@"%ux%u", lws[i], lhs[i]]]) { lw = lws[i]; lh = lhs[i]; }
    unsigned pw = retina ? lws[2] * 2 : w, ph = retina ? lhs[2] * 2 : h;   // largest pixel size needed
    say(@"starting: %@ %ux%u @ %.0f Hz, desktop %ux%u%@%@", client, w, h, hz, lw, lh, retina ? @" Retina" : @"",
        last ? @" (remembered)" : @"");
    IOPMAssertionID act = 0;   // a dark (or locked and dark) Mac streams nothing, so wake the screens first
    IOPMAssertionDeclareUserActivity(CFSTR("smvd-display start"), kIOPMUserActiveLocal, &act);

    CGVirtualDisplayDescriptor *desc = [CGVirtualDisplayDescriptor new];
    desc.queue = dispatch_queue_create("smvd-display", DISPATCH_QUEUE_SERIAL);
    desc.name = @"Sunshine Virtual Display"; desc.maxPixelsWide = pw; desc.maxPixelsHigh = ph;
    double macPpi = retina ? 220.0 : 110.0;   // what macOS is told, so it treats the display as Retina or not
    desc.sizeInMillimeters = CGSizeMake(pw / macPpi * 25.4, ph / macPpi * 25.4);
    desc.vendorID = 0x534D; desc.productID = 0x5644; desc.serialNum = 1;
    gDisplay = [[CGVirtualDisplay alloc] initWithDescriptor:desc];
    if (!gDisplay || gDisplay.displayID == 0) { say(@"error: could not create the virtual display"); return 1; }
    CGVirtualDisplaySettings *st = [CGVirtualDisplaySettings new];
    st.hiDPI = retina;   // with Retina, macOS needs both the size and its 2x pixel mode to offer "looks like" a size
    NSMutableArray *modes = [NSMutableArray array];
    if (retina) for (int k = 0; k < 3; k++) {   // default first: macOS labels the first mode "Default"
        int i = (int[]){1, 2, 0}[k];
        if (i != 1 && lws[i] == lws[1]) continue;
        [modes addObject:[[CGVirtualDisplayMode alloc] initWithWidth:lws[i] * 2 height:lhs[i] * 2 refreshRate:hz]];
        [modes addObject:[[CGVirtualDisplayMode alloc] initWithWidth:lws[i] height:lhs[i] refreshRate:hz]];
    } else [modes addObject:[[CGVirtualDisplayMode alloc] initWithWidth:w height:h refreshRate:hz]];
    st.modes = modes;
    if (![gDisplay applySettings:st]) { say(@"error: applySettings failed"); return 1; }
    CGDirectDisplayID v = gDisplay.displayID;
    for (int i = 0; i < 50 && !inList(v, YES); i++) usleep(100000);
    usleep(500000);

    signal(SIGINT, SIG_IGN); signal(SIGTERM, SIG_IGN); signal(SIGHUP, SIG_IGN);
    for (int sig = 0, sigs[] = {SIGINT, SIGTERM, SIGHUP}; sig < 3; sig++) {
        dispatch_source_t src = dispatch_source_create(DISPATCH_SOURCE_TYPE_SIGNAL, sigs[sig], 0, dispatch_get_main_queue());
        dispatch_source_set_event_handler(src, ^{ teardownAndExit(); });
        dispatch_resume(src); CFBridgingRetain(src);
    }
    IOPMAssertionID noSleep = 0;
    IOPMAssertionCreateWithName(kIOPMAssertionTypePreventUserIdleDisplaySleep, kIOPMAssertionLevelOn, CFSTR("smvd-display streaming"), &noSleep);

    NSMutableArray *saved = [NSMutableArray array];
    CGDirectDisplayID a[32]; uint32_t n = 0; CGGetActiveDisplayList(32, a, &n);
    for (uint32_t i = 0; i < n; i++) if (a[i] != v) {
        CGRect b = CGDisplayBounds(a[i]);
        [saved addObject:@{@"id": @(a[i]), @"x": @((int)b.origin.x), @"y": @((int)b.origin.y)}];
    }
    gSaved = saved;

    CGDisplayConfigRef cfg; CGBeginDisplayConfiguration(&cfg);
    CGConfigureDisplayOrigin(cfg, v, 0, 0);
    say(@"virtual display %u is main: %@", v, CGCompleteDisplayConfiguration(cfg, kCGConfigureForSession) == kCGErrorSuccess ? @"ok" : @"failed");
    usleep(300000);

    // saved before switching off, so "restore" works even if this process dies
    [[NSJSONSerialization dataWithJSONObject:saved options:0 error:nil] writeToFile:path(@"saved-displays.json") atomically:YES];
    for (NSDictionary *s in saved) {
        CGDirectDisplayID d = [s[@"id"] unsignedIntValue];
        say(@"turning display %u off: %@", d, setEnabled(d, false) == kCGErrorSuccess ? @"ok" : @"failed");
    }
    usleep(300000);
    CGDisplayModeRef mode = findMode(v, lw, lh, retina ? lw * 2 : w);
    if (mode) {
        CGBeginDisplayConfiguration(&cfg);
        CGConfigureDisplayWithDisplayMode(cfg, v, mode, NULL);
        say(@"desktop size %ux%u: %@", lw, lh, CGCompleteDisplayConfiguration(cfg, kCGConfigureForSession) == kCGErrorSuccess ? @"ok" : @"failed");
        CGDisplayModeRelease(mode);
    } else say(@"desktop size %ux%u not offered, keeping the default", lw, lh);
    [@"" writeToFile:path(@"ready") atomically:YES encoding:NSUTF8StringEncoding error:nil];
    say(@"ready, main display %u", CGMainDisplayID());
    watch(watchPid);
    CFRunLoopRun();
    return 0;
}

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        gDir = [@(argv[0]) stringByResolvingSymlinksInPath].stringByDeletingLastPathComponent;
        if (![gDir hasPrefix:@"/"]) gDir = [NSFileManager.defaultManager.currentDirectoryPath stringByAppendingPathComponent:gDir];
        NSString *cmd = argc > 1 ? @(argv[1]) : @"list";
        if ([cmd isEqualToString:@"list"]) { list(); return 0; }
        if ([cmd isEqualToString:@"restore"]) return restore();
        if ([cmd isEqualToString:@"lock"]) return lockScreen();
        if ([cmd isEqualToString:@"remember"]) return remember();
        if ([cmd isEqualToString:@"run"]) {
            unsigned w = 0, h = 0; double hz = 60; pid_t watchPid = 0; NSString *client = @"client";
            for (int i = 2; i + 1 < argc; i += 2) {
                if (!strcmp(argv[i], "--width")) w = atoi(argv[i + 1]);
                else if (!strcmp(argv[i], "--height")) h = atoi(argv[i + 1]);
                else if (!strcmp(argv[i], "--hz")) hz = atof(argv[i + 1]);
                else if (!strcmp(argv[i], "--client") && argv[i + 1][0]) client = @(argv[i + 1]);
                else if (!strcmp(argv[i], "--watch-pid")) watchPid = atoi(argv[i + 1]);
            }
            if (w < 640 || h < 480 || hz < 1) { fprintf(stderr, "run needs --width >= 640 --height >= 480\n"); return 2; }
            [[NSFileManager defaultManager] removeItemAtPath:path(@"ready") error:nil];
            return run(w, h, hz, client, watchPid);
        }
        fprintf(stderr, "usage: smvd-display run --width W --height H [--hz N] [--client NAME] | remember | restore | lock | list\n");
        return 2;
    }
}
