#import "KPPaths.h"
#import <Foundation/Foundation.h>
#include "../Effects/KPConfig.h"

// What was read for one Resources folder: the cfg's directory section, unquoted, and the localized folder.
@interface KPPathsInfo : NSObject {
@public
    NSString *localized, *cfgFile;
    NSMutableDictionary *values;   // lower-cased key -> raw value
}
@end
@implementation KPPathsInfo
- (void)dealloc { [localized release]; [cfgFile release]; [values release]; [super dealloc]; }
@end

static NSMutableDictionary *gInfos;

void KPPathsReset(void)
{
    @synchronized ([KPPathsInfo class]) { [gInfos release]; gInfos = nil; }
}

static NSString *unquoted(const char *v)
{
    NSString *s = [NSString stringWithUTF8String:v] ?: [NSString stringWithCString:v encoding:NSMacOSRomanStringEncoding];
    s = [s stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
    if ([s length] >= 2 && [s hasPrefix:@"\""]) {
        NSRange close = [s rangeOfString:@"\"" options:0 range:NSMakeRange(1, [s length] - 1)];
        if (close.location != NSNotFound) s = [s substringWithRange:NSMakeRange(1, close.location - 1)];
    }
    return s;
}

// The cfg's own keys of [LoginlessDirectoryOrganization] that the port asks for; KPConfig has no enumeration, so they are named.
static NSArray *directoryKeys(void)
{
    static NSArray *keys;
    if (!keys) keys = [@[@"Delimiter", @"LibraryExtension", @"ApplicationResourcesPath", @"ApplicationNonLocalizedResourcesPath",
        @"DataPath", @"DataNonLocalizedPath", @"GraphicsTransitionsPath", @"SoundTransitionsPath", @"SoundTransitionsFilePath",
        @"EaselDocumentsDirname", @"PickerDocumentsDirname", @"TemporarySlidesDirname", @"OpenIdeaMachinePath",
        @"CommonLibraryDirname", @"CommonNonLocalizedLibraryDirname", @"LibraryInsideAppSupportSubPath",
        @"InternalLibraryLocationPath", @"InternalLibraryNonLocalizedLocationPath", @"UserLibraryPath",
        @"CommonBackgroundsDirname", @"CommonSoundsDirname", @"CommonStampsDirname", @"CommonStickersDirname",
        @"CommonToonsDirname", @"CommonIdeaGenDirname", @"CommonMoviesDirName", @"CommonFramesDirName",
        @"CommonNonLocalizedBackgroundsDirname", @"CommonNonLocalizedSoundsDirname", @"CommonNonLocalizedStampsDirname",
        @"CommonNonLocalizedStickersDirname", @"CommonNonLocalizedToonsDirname", @"CommonNonLocalizedIdeaGenDirname",
        @"CommonNonLocalizedMoviesDirName", @"CommonNonLocalizedFramesDirName",
        @"UserBackgroundFile", @"UserSoundsFile", @"UserStampsFile", @"UserStickersFile", @"UserToonsFile", @"UserMoviesFile",
        @"UserFramesFile", @"UserBaseSupportPath", @"UserSupportPath", @"DirUsers"] retain];
    return keys;
}

static KPPathsInfo *infoFor(NSString *resources)
{
    if (!resources) return nil;
    @synchronized ([KPPathsInfo class]) {
        if (!gInfos) gInfos = [[NSMutableDictionary alloc] init];
        KPPathsInfo *info = gInfos[resources];
        if (info) return info;
        info = [[[KPPathsInfo alloc] init] autorelease];
        NSFileManager *fm = [NSFileManager defaultManager];
        // The localized folder: the known ones first, then any .lproj with the app's strings.
        NSMutableArray *candidates = [NSMutableArray arrayWithArray:@[@"en.lproj", @"English.lproj", @"en_UK.lproj", @"en_GB.lproj", @"Spanish.lproj", @"es.lproj"]];
        for (NSString *name in [[fm contentsOfDirectoryAtPath:resources error:NULL] sortedArrayUsingSelector:@selector(compare:)])
            if ([[name pathExtension] isEqualToString:@"lproj"] && ![candidates containsObject:name]) [candidates addObject:name];
        for (NSString *name in candidates) {
            NSString *folder = [resources stringByAppendingPathComponent:name];
            if ([fm fileExistsAtPath:[folder stringByAppendingPathComponent:@"Localizable.strings"]]) { info->localized = [folder retain]; break; }
        }
        if (!info->localized) info->localized = [resources retain];
        NSString *cfg = [info->localized stringByAppendingPathComponent:@"KPD3.cfg"];
        if (![fm fileExistsAtPath:cfg]) cfg = [resources stringByAppendingPathComponent:@"KPD3.cfg"];
        info->cfgFile = [cfg retain];
        info->values = [[NSMutableDictionary alloc] init];
        KPConfig *config = KPConfigCreateWithFile([cfg fileSystemRepresentation]);
        if (config) {
            for (NSString *key in directoryKeys()) {
                const char *v = NULL;
                if (KPConfigGetString(config, "LoginlessDirectoryOrganization", [key UTF8String], &v) && v)
                    info->values[[key lowercaseString]] = unquoted(v);
            }
            KPConfigFree(config);
        }
        // The SYS_* names the original's path object fills in (FUN_0017a5f6).
        NSMutableDictionary *sys = info->values;
        sys[@"sys_bundle_resorces_path"] = resources;
        NSString *display = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleDisplayName"]
            ?: [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleName"] ?: @"Kid Pix 3D";
        sys[@"sys_bundle_display_name"] = display;
        sys[@"sys_root_path"] = @"/";
        sys[@"sys_users_path"] = @"/Users";
        sys[@"sys_home_path"] = NSHomeDirectory();
        struct { NSSearchPathDirectory d; NSSearchPathDomainMask m; NSString *k; } dirs[] = {
            {NSDocumentDirectory, NSUserDomainMask, @"sys_user_documents_path"},
            {NSApplicationSupportDirectory, NSLocalDomainMask, @"sys_local_application_support_path"},
            {NSApplicationSupportDirectory, NSUserDomainMask, @"sys_user_application_support_path"},
            {NSApplicationSupportDirectory, NSNetworkDomainMask, @"sys_network_application_support_path"},
            {NSPicturesDirectory, NSUserDomainMask, @"sys_user_pictures_path"},
            {NSMoviesDirectory, NSUserDomainMask, @"sys_user_movies_path"},
            {NSMusicDirectory, NSUserDomainMask, @"sys_user_sounds_path"},
        };
        for (size_t i = 0; i < sizeof dirs / sizeof *dirs; i++) {
            NSString *p = [NSSearchPathForDirectoriesInDomains(dirs[i].d, dirs[i].m, YES) firstObject];
            if (p) sys[dirs[i].k] = p;
        }
        sys[@"sys_tmp_folder_path"] = NSTemporaryDirectory();
        gInfos[resources] = info;
        return info;
    }
}

static NSString *expand(KPPathsInfo *info, NSString *value, int depth)
{
    if (!value || depth > 16) return nil;
    NSMutableString *out = [NSMutableString string];
    NSUInteger i = 0, n = [value length];
    while (i < n) {
        NSRange open = [value rangeOfString:@"$(" options:0 range:NSMakeRange(i, n - i)];
        if (open.location == NSNotFound) { [out appendString:[value substringFromIndex:i]]; break; }
        NSRange close = [value rangeOfString:@")" options:0 range:NSMakeRange(open.location, n - open.location)];
        if (close.location == NSNotFound) return nil;
        [out appendString:[value substringWithRange:NSMakeRange(i, open.location - i)]];
        NSString *name = [[value substringWithRange:NSMakeRange(open.location + 2, close.location - open.location - 2)] lowercaseString];
        NSString *sub = expand(info, info->values[name], depth + 1);
        if (!sub) return nil;
        [out appendString:sub];
        i = close.location + 1;
    }
    return out;
}

static NSString *cfgValue(KPPathsInfo *info, NSString *key)
{
    return expand(info, info->values[[key lowercaseString]], 0);
}

NSString *KPCfgPath(NSString *resources, NSString *key)
{
    KPPathsInfo *info = infoFor(resources);
    return info ? cfgValue(info, key) : nil;
}

NSString *KPConfigFilePath(NSString *resources)
{
    return infoFor(resources)->cfgFile;
}

NSString *KPLocalizedFolder(NSString *resources)
{
    return infoFor(resources)->localized ?: resources;
}

static NSString *kindKey(NSString *kind, BOOL nonLocalized)
{
    NSString *suffix = ([kind isEqualToString:@"Movies"] || [kind isEqualToString:@"Frames"]) ? @"DirName" : @"Dirname";
    return [NSString stringWithFormat:@"Common%@%@%@", nonLocalized ? @"NonLocalized" : @"", kind, suffix];
}

NSString *KPLibraryKindDirname(NSString *resources, NSString *kind, BOOL nonLocalized)
{
    KPPathsInfo *info = infoFor(resources);
    if (!info) return kind;
    NSString *name = nonLocalized ? cfgValue(info, kindKey(kind, YES)) : nil;
    if (![name length]) name = cfgValue(info, kindKey(kind, NO));
    return [name length] ? name : kind;
}

NSString *KPResourcePath(NSString *resources, NSString *relative)
{
    if (!resources) return relative;
    KPPathsInfo *info = infoFor(resources);
    NSString *fallback = [resources stringByAppendingPathComponent:relative];
    if (!info) return fallback;
    if ([relative isEqualToString:@"en.lproj/KPD3.cfg"]) return info->cfgFile;
    if ([relative hasPrefix:@"en.lproj/Data/"]) {
        NSString *data = cfgValue(info, @"DataPath");
        return data ? [data stringByAppendingPathComponent:[relative substringFromIndex:14]] : fallback;
    }
    if ([relative hasPrefix:@"Data/"]) {
        NSString *data = cfgValue(info, @"DataNonLocalizedPath");
        if (![data length]) data = cfgValue(info, @"DataPath");
        return data ? [data stringByAppendingPathComponent:[relative substringFromIndex:5]] : fallback;
    }
    if ([relative isEqualToString:@"en.lproj/Libraries"] || [relative hasPrefix:@"en.lproj/Libraries/"]) {
        NSString *base = cfgValue(info, @"InternalLibraryLocationPath"), *dir = cfgValue(info, @"CommonLibraryDirname");
        if (!base || !dir) return fallback;
        NSString *path = [base stringByAppendingPathComponent:dir];
        NSArray *rest = [[relative substringFromIndex:18] pathComponents];
        if ([rest count] && [rest[0] isEqualToString:@"/"]) rest = [rest subarrayWithRange:NSMakeRange(1, [rest count] - 1)];
        if ([rest count]) {
            path = [path stringByAppendingPathComponent:KPLibraryKindDirname(resources, rest[0], NO)];
            for (NSUInteger k = 1; k < [rest count]; k++) path = [path stringByAppendingPathComponent:rest[k]];
        }
        return path;
    }
    if ([relative isEqualToString:@"en.lproj/Idea Machine"]) {
        NSString *base = cfgValue(info, @"ApplicationResourcesPath"), *dir = cfgValue(info, @"CommonIdeaGenDirname");
        return base && dir ? [base stringByAppendingPathComponent:dir] : fallback;
    }
    if ([relative isEqualToString:@"en.lproj/Kid Pix User Guide.pdf"]) {
        NSString *guide = [info->localized stringByAppendingPathComponent:@"Kid Pix User Guide.pdf"];
        if ([[NSFileManager defaultManager] fileExistsAtPath:guide]) return guide;
        for (NSString *name in [[NSFileManager defaultManager] contentsOfDirectoryAtPath:info->localized error:NULL])
            if ([[[name pathExtension] lowercaseString] isEqualToString:@"pdf"]) return [info->localized stringByAppendingPathComponent:name];
        return fallback;
    }
    if ([relative hasPrefix:@"en.lproj/"]) return [info->localized stringByAppendingPathComponent:[relative substringFromIndex:9]];
    return fallback;
}

const char *KPResourceFSPath(const char *resources, const char *relative)
{
    if (!resources) return relative;
    return [KPResourcePath([NSString stringWithUTF8String:resources], [NSString stringWithUTF8String:relative]) fileSystemRepresentation];
}

NSString *KPLocalized(NSString *key, NSString *fallback)
{
    static NSDictionary *strings;
    static BOOL read;
    if (!read) {
        read = YES;
        const char *env = getenv("KP3D_RESOURCES");
        NSString *res = env ? [NSString stringWithUTF8String:env] : [[NSBundle mainBundle] resourcePath];
        if (res) strings = [[NSDictionary dictionaryWithContentsOfFile:[KPLocalizedFolder(res) stringByAppendingPathComponent:@"Localizable.strings"]] retain];
    }
    NSString *s = key ? strings[key] : nil;
    return [s isKindOfClass:[NSString class]] && [s length] ? s : fallback;
}
