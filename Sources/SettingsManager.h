#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

extern NSString *const PCFSettingsDidChangeNotification;
extern NSString *const PCFAlbumSelectionDidChangeNotification;

typedef NS_ENUM(NSInteger, PCFTransitionStyle) {
    PCFTransitionCrossfade = 0,
    PCFTransitionZoomFade = 1,
    PCFTransitionSlide = 2,
    PCFTransitionNone = 3
};

typedef NS_ENUM(NSInteger, PCFPhotoScaleMode) {
    PCFPhotoScaleAspectFitBlur = 0,
    PCFPhotoScaleAspectFill = 1,
    PCFPhotoScaleAspectFitBlack = 2
};

typedef NS_ENUM(NSInteger, PCFClockPosition) {
    PCFClockPositionBottomLeft = 0,
    PCFClockPositionBottomRight = 1,
    PCFClockPositionTopLeft = 2,
    PCFClockPositionTopRight = 3,
    PCFClockPositionCenter = 4
};

typedef NS_ENUM(NSInteger, PCFClockFontStyle) {
    PCFClockFontUltraLight = 0,
    PCFClockFontMonospace = 1,
    PCFClockFontBold = 2,
    PCFClockFontSerif = 3,
    PCFClockFontAvenir = 4
};

typedef NS_ENUM(NSInteger, PCFClockSize) {
    PCFClockSizeSmall = 0,
    PCFClockSizeMedium = 1,
    PCFClockSizeLarge = 2
};

@interface SettingsManager : NSObject

+ (instancetype)sharedManager;

@property (nonatomic, copy, nullable) NSString *selectedAlbumIdentifier;
@property (nonatomic, copy) NSString *selectedAlbumTitle;

@property (nonatomic, assign) NSTimeInterval slideshowInterval;
@property (nonatomic, assign) PCFTransitionStyle transitionStyle;
@property (nonatomic, assign) BOOL shuffleEnabled;
@property (nonatomic, assign) PCFPhotoScaleMode photoScaleMode;
@property (nonatomic, assign) BOOL keepScreenAwake;

@property (nonatomic, assign) PCFClockPosition clockPosition;
@property (nonatomic, assign) PCFClockFontStyle clockFontStyle;
@property (nonatomic, assign) PCFClockSize clockSize;
@property (nonatomic, assign) BOOL use24HourFormat;
@property (nonatomic, assign) BOOL showSeconds;
@property (nonatomic, assign) BOOL showDateAndWeekday;
@property (nonatomic, assign) BOOL showClockBackdrop;

+ (NSArray<NSNumber *> *)availableIntervals;
+ (NSString *)displayNameForInterval:(NSTimeInterval)interval;
+ (NSString *)displayNameForTransitionStyle:(PCFTransitionStyle)style;
+ (NSString *)displayNameForPhotoScaleMode:(PCFPhotoScaleMode)mode;
+ (NSString *)displayNameForClockPosition:(PCFClockPosition)position;
+ (NSString *)displayNameForClockFontStyle:(PCFClockFontStyle)style;
+ (NSString *)displayNameForClockSize:(PCFClockSize)size;

@end

NS_ASSUME_NONNULL_END
