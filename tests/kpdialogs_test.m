// The original's dialogs of en.lproj/Data/*.MHK come up as views of their own picture's size with their buttons.
#import "../src/App/KPEaselView.h"
static int fails;
#define CHECK(c, m) do { if (!(c)) { printf("FAIL %s\n", m); fails++; } } while (0)
int main(void)
{
    @autoreleasepool {
        [NSApplication sharedApplication];
        const char *res = getenv("KP3D_RESOURCES");
        if (!res) { puts("kpdialogs: skipped (no KP3D_RESOURCES)"); return 0; }
        NSString *root = [NSString stringWithUTF8String:res];
        setenv("KP3D_NOSOUND", "1", 1);
        NSArray *names = @[@"EnterName", @"EnterSnd", @"SlideShow", @"TimerSettings", @"TransSound", @"RDlgLogin", @"RFlattenDlg", @"RPickBgColorDlg", @"RPronounceDlg", @"RABCTextDlg", @"StampEd", @"PickerUndo"];
        for (NSString *n in names) {
            KPEaselView *v = [KPEaselView dialogViewWithResourcesPath:root name:n];
            char m[100]; snprintf(m, sizeof m, "%s loads", [n UTF8String]);
            CHECK(v != nil && v.frame.size.width > 50 && v.frame.size.height > 50, m);
            if (v) printf("%s %.0fx%.0f buttons %lu\n", [n UTF8String], v.frame.size.width, v.frame.size.height, (unsigned long)v.buttonCount);
            if (v && getenv("KP3D_DIALOG_PNG")) {
                NSBitmapImageRep *rep = [v bitmapImageRepForCachingDisplayInRect:v.bounds];
                [v cacheDisplayInRect:v.bounds toBitmapImageRep:rep];
                [[rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:[NSString stringWithFormat:@"%s/dialog_%@.png", getenv("KP3D_DIALOG_PNG"), n] atomically:YES];
            }
        }
        KPEaselView *e = [KPEaselView dialogViewWithResourcesPath:root name:@"EnterName"];
        CHECK([e rectForMessage:1396].size.width == 108 && [e rectForMessage:1396].origin.x > [e rectForMessage:1395].origin.x, "OK (1396) sits right of Cancel (1395) inside the dialog");
        {   // the title bar carries no spare button pill (script 7210, a 108 x 44 pill drawn as picture before)
            NSBitmapImageRep *rep = [e bitmapImageRepForCachingDisplayInRect:e.bounds];
            [e cacheDisplayInRect:e.bounds toBitmapImageRep:rep];
            NSColor *c = [[rep colorAtX:225 y:45] colorUsingColorSpace:NSColorSpace.sRGBColorSpace];
            CHECK(c.brightnessComponent > 0.5, "no spare pill on EnterName's title bar");
        }
        __block int got = 0;
        e.messageHandler = ^(int msg) { got = msg; };
        [e pressMessage:1396];
        CHECK(got == 1396, "a press sends the message");
        // the controls the app lays over each dialog sit inside its picture and clear of every button
        struct { const char *name; NSRect r[4]; int count; } overlays[] = {
            {"TimerSettings", {{199, 124, 35, 22}}, 1},
            {"TransSound", {{197, 95, 215, 28}, {197, 216, 215, 28}}, 2},
            {"EnterName", {{124, 106, 248, 26}}, 1},
            {"RPickBgColorDlg", {{78, 136, 44, 44}, {140, 124, 280, 72}}, 2},
            {"RPronounceDlg", {{96, 174, 228, 28}, {96, 280, 228, 28}}, 2},
            {"RDlgLogin", {{84, 106, 206, 24}, {74, 174, 194, 196}}, 2},
            {"SlideShow", {{228, 204, 22, 22}, {398, 204, 22, 22}}, 2},
            {"StampEd", {{137, 105, 256, 256}, {436, 106, 44, 44}, {421, 176, 72, 16}, {421, 199, 78, 169}}, 4}};
        for (size_t k = 0; k < sizeof overlays / sizeof overlays[0]; k++) {
            KPEaselView *d = [KPEaselView dialogViewWithResourcesPath:root name:[NSString stringWithUTF8String:overlays[k].name]];
            for (int j = 0; j < overlays[k].count && d; j++) {
                NSRect r = overlays[k].r[j];
                char m[120];
                snprintf(m, sizeof m, "%s overlay %d is inside the picture", overlays[k].name, j);
                CHECK(NSContainsRect(d.bounds, r), m);
                for (NSNumber *msg in [d buttonMessages]) {
                    NSRect b = [d rectForMessage:[msg intValue]];
                    snprintf(m, sizeof m, "%s overlay %d clear of button %d", overlays[k].name, j, [msg intValue]);
                    CHECK(NSIsEmptyRect(b) || !NSIntersectsRect(b, r) || (!strcmp(overlays[k].name, "TimerSettings") && [msg intValue] == 1407) || (!strcmp(overlays[k].name, "SlideShow") && ([msg intValue] == 1415 || [msg intValue] == 1416)), m);   // the field sits in the "After" row's own hot area
                }
            }
        }
        CHECK([KPEaselView dialogViewWithResourcesPath:root name:@"NoSuchDialog"] == nil, "no archive, no dialog");
    }
    puts(fails ? "kpdialogs FAILED" : "kpdialogs: all passed");
    return fails != 0;
}
