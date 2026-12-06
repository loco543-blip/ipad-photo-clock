#import "SettingsManager.h"

NSString *const PCFSettingsDidChangeNotification = @"PCFSettingsDidChangeNotification";
NSString *const PCFAlbumSelectionDidChangeNotification = @"PCFAlbumSelectionDidChangeNotification";

static NSString *const kKeyAlbumIdentifier = @"PCFSelectedAlbumIdentifier";
static NSString *const kKeyAlbumTitle = @"PCFSelectedAlbumTitle";
static NSString *const kKeySlideshowInterval = @"PCFSlideshowInterval";
static NSString *const kKeyTransitionStyle = @"PCFTransitionStyle";
static NSString *const kKeyShuffleEnabled = @"PCFShuffleEnabled";
static NSString *const kKeyPhotoScaleMode = @"PCFPhotoScaleMode";
static NSString *const kKeyKeepScreenAwake = @"PCFKeepScreenAwake";
static NSString *const kKeyClockPosition = @"PCFClockPosition";
static NSString *const kKeyClockFontStyle = @"PCFClockFontStyle";
static NSString *const kKeyClockSize = @"PCFClockSize";
static NSString *const kKeyUse24HourFormat = @"PCFUse24HourFormat";
static NSString *const kKeyShowSeconds = @"PCFShowSeconds";
static NSString *const kKeyShowDateAndWeekday = @"PCFShowDateAndWeekday";
static NSString *const kKeyShowClockBackdrop = @"PCFShowClockBackdrop";

@implementation SettingsManager

+ (instancetype)sharedManager {
    static SettingsManager *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[SettingsManager alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        [[NSUserDefaults standardUserDefaults] registerDefaults:@{
            kKeyAlbumTitle: @"所有照片",
            kKeySlideshowInterval: @(15.0),
            kKeyTransitionStyle: @(PCFTransitionCrossfade),
            kKeyShuffleEnabled: @(YES),
            kKeyPhotoScaleMode: @(PCFPhotoScaleAspectFitBlur),
            kKeyKeepScreenAwake: @(YES),
            kKeyClockPosition: @(PCFClockPositionBottomLeft),
            kKeyClockFontStyle: @(PCFClockFontUltraLight),
            kKeyClockSize: @(PCFClockSizeLarge),
            kKeyUse24HourFormat: @(YES),
            kKeyShowSeconds: @(NO),
            kKeyShowDateAndWeekday: @(YES),
            kKeyShowClockBackdrop: @(YES)
        }];
    }
    return self;
}

- (void)notifyChange {
    [[NSUserDefaults standardUserDefaults] synchronize];
    [[NSNotificationCenter defaultCenter] postNotificationName:PCFSettingsDidChangeNotification object:self];
}

- (void)notifyAlbumChange {
    [[NSUserDefaults standardUserDefaults] synchronize];
    [[NSNotificationCenter defaultCenter] postNotificationName:PCFAlbumSelectionDidChangeNotification object:self];
    [[NSNotificationCenter defaultCenter] postNotificationName:PCFSettingsDidChangeNotification object:self];
}

#pragma mark - Properties

- (NSString *)selectedAlbumIdentifier {
    return [[NSUserDefaults standardUserDefaults] stringForKey:kKeyAlbumIdentifier];
}

- (void)setSelectedAlbumIdentifier:(NSString *)selectedAlbumIdentifier {
    if (selectedAlbumIdentifier.length > 0) {
        [[NSUserDefaults standardUserDefaults] setObject:selectedAlbumIdentifier forKey:kKeyAlbumIdentifier];
    } else {
        [[NSUserDefaults standardUserDefaults] removeObjectForKey:kKeyAlbumIdentifier];
    }
    [self notifyAlbumChange];
}

- (NSString *)selectedAlbumTitle {
    NSString *title = [[NSUserDefaults standardUserDefaults] stringForKey:kKeyAlbumTitle];
    return title.length > 0 ? title : @"所有照片";
}

- (void)setSelectedAlbumTitle:(NSString *)selectedAlbumTitle {
    [[NSUserDefaults standardUserDefaults] setObject:(selectedAlbumTitle ?: @"所有照片") forKey:kKeyAlbumTitle];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

- (NSTimeInterval)slideshowInterval {
    NSTimeInterval val = [[NSUserDefaults standardUserDefaults] doubleForKey:kKeySlideshowInterval];
    return val >= 3.0 ? val : 15.0;
}

- (void)setSlideshowInterval:(NSTimeInterval)slideshowInterval {
    [[NSUserDefaults standardUserDefaults] setDouble:slideshowInterval forKey:kKeySlideshowInterval];
    [self notifyChange];
}

- (PCFTransitionStyle)transitionStyle {
    return (PCFTransitionStyle)[[NSUserDefaults standardUserDefaults] integerForKey:kKeyTransitionStyle];
}

- (void)setTransitionStyle:(PCFTransitionStyle)transitionStyle {
    [[NSUserDefaults standardUserDefaults] setInteger:transitionStyle forKey:kKeyTransitionStyle];
    [self notifyChange];
}

- (BOOL)shuffleEnabled {
    return [[NSUserDefaults standardUserDefaults] boolForKey:kKeyShuffleEnabled];
}

- (void)setShuffleEnabled:(BOOL)shuffleEnabled {
    [[NSUserDefaults standardUserDefaults] setBool:shuffleEnabled forKey:kKeyShuffleEnabled];
    [self notifyAlbumChange];
}

- (PCFPhotoScaleMode)photoScaleMode {
    return (PCFPhotoScaleMode)[[NSUserDefaults standardUserDefaults] integerForKey:kKeyPhotoScaleMode];
}

- (void)setPhotoScaleMode:(PCFPhotoScaleMode)photoScaleMode {
    [[NSUserDefaults standardUserDefaults] setInteger:photoScaleMode forKey:kKeyPhotoScaleMode];
    [self notifyChange];
}

- (BOOL)keepScreenAwake {
    return [[NSUserDefaults standardUserDefaults] boolForKey:kKeyKeepScreenAwake];
}

- (void)setKeepScreenAwake:(BOOL)keepScreenAwake {
    [[NSUserDefaults standardUserDefaults] setBool:keepScreenAwake forKey:kKeyKeepScreenAwake];
    [self notifyChange];
}

- (PCFClockPosition)clockPosition {
    return (PCFClockPosition)[[NSUserDefaults standardUserDefaults] integerForKey:kKeyClockPosition];
}

- (void)setClockPosition:(PCFClockPosition)clockPosition {
    [[NSUserDefaults standardUserDefaults] setInteger:clockPosition forKey:kKeyClockPosition];
    [self notifyChange];
}

- (PCFClockFontStyle)clockFontStyle {
    return (PCFClockFontStyle)[[NSUserDefaults standardUserDefaults] integerForKey:kKeyClockFontStyle];
}

- (void)setClockFontStyle:(PCFClockFontStyle)clockFontStyle {
    [[NSUserDefaults standardUserDefaults] setInteger:clockFontStyle forKey:kKeyClockFontStyle];
    [self notifyChange];
}

- (PCFClockSize)clockSize {
    return (PCFClockSize)[[NSUserDefaults standardUserDefaults] integerForKey:kKeyClockSize];
}

- (void)setClockSize:(PCFClockSize)clockSize {
    [[NSUserDefaults standardUserDefaults] setInteger:clockSize forKey:kKeyClockSize];
    [self notifyChange];
}

- (BOOL)use24HourFormat {
    return [[NSUserDefaults standardUserDefaults] boolForKey:kKeyUse24HourFormat];
}

- (void)setUse24HourFormat:(BOOL)use24HourFormat {
    [[NSUserDefaults standardUserDefaults] setBool:use24HourFormat forKey:kKeyUse24HourFormat];
    [self notifyChange];
}

- (BOOL)showSeconds {
    return [[NSUserDefaults standardUserDefaults] boolForKey:kKeyShowSeconds];
}

- (void)setShowSeconds:(BOOL)showSeconds {
    [[NSUserDefaults standardUserDefaults] setBool:showSeconds forKey:kKeyShowSeconds];
    [self notifyChange];
}

- (BOOL)showDateAndWeekday {
    return [[NSUserDefaults standardUserDefaults] boolForKey:kKeyShowDateAndWeekday];
}

- (void)setShowDateAndWeekday:(BOOL)showDateAndWeekday {
    [[NSUserDefaults standardUserDefaults] setBool:showDateAndWeekday forKey:kKeyShowDateAndWeekday];
    [self notifyChange];
}

- (BOOL)showClockBackdrop {
    return [[NSUserDefaults standardUserDefaults] boolForKey:kKeyShowClockBackdrop];
}

- (void)setShowClockBackdrop:(BOOL)showClockBackdrop {
    [[NSUserDefaults standardUserDefaults] setBool:showClockBackdrop forKey:kKeyShowClockBackdrop];
    [self notifyChange];
}

#pragma mark - Display Helpers

+ (NSArray<NSNumber *> *)availableIntervals {
    return @[@5, @10, @15, @30, @60, @180, @300, @600];
}

+ (NSString *)displayNameForInterval:(NSTimeInterval)interval {
    NSInteger seconds = (NSInteger)llround(interval);
    if (seconds < 60) {
        return [NSString stringWithFormat:@"%ld 秒", (long)seconds];
    }
    NSInteger minutes = seconds / 60;
    return [NSString stringWithFormat:@"%ld 分鐘", (long)minutes];
}

+ (NSString *)displayNameForTransitionStyle:(PCFTransitionStyle)style {
    switch (style) {
        case PCFTransitionCrossfade: return @"淡入淡出";
        case PCFTransitionZoomFade: return @"柔焦縮放淡入";
        case PCFTransitionSlide: return @"滑動切換";
        case PCFTransitionNone: return @"立即切換（無動畫）";
    }
}

+ (NSString *)displayNameForPhotoScaleMode:(PCFPhotoScaleMode)mode {
    switch (mode) {
        case PCFPhotoScaleAspectFitBlur: return @"完整顯示（模糊背景）";
        case PCFPhotoScaleAspectFill: return @"填滿螢幕（裁切）";
        case PCFPhotoScaleAspectFitBlack: return @"完整顯示（黑色留邊）";
    }
}

+ (NSString *)displayNameForClockPosition:(PCFClockPosition)position {
    switch (position) {
        case PCFClockPositionBottomLeft: return @"左下角";
        case PCFClockPositionBottomRight: return @"右下角";
        case PCFClockPositionTopLeft: return @"左上角";
        case PCFClockPositionTopRight: return @"右上角";
        case PCFClockPositionCenter: return @"畫面中央";
    }
}

+ (NSString *)displayNameForClockFontStyle:(PCFClockFontStyle)style {
    switch (style) {
        case PCFClockFontUltraLight: return @"極細現代";
        case PCFClockFontMonospace: return @"等寬數字";
        case PCFClockFontBold: return @"粗體醒目";
        case PCFClockFontSerif: return @"經典襯線 (Georgia)";
        case PCFClockFontAvenir: return @"幾何簡約 (Avenir)";
    }
}

+ (NSString *)displayNameForClockSize:(PCFClockSize)size {
    switch (size) {
        case PCFClockSizeSmall: return @"小";
        case PCFClockSizeMedium: return @"中";
        case PCFClockSizeLarge: return @"大";
    }
}

@end
