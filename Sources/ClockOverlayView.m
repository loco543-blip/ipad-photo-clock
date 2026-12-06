#import "ClockOverlayView.h"
#import "SettingsManager.h"

@interface ClockOverlayView ()

@property (nonatomic, strong) UILabel *timeLabel;
@property (nonatomic, strong) UILabel *dateLabel;
@property (nonatomic, strong) UIStackView *stackView;
@property (nonatomic, strong) NSDateFormatter *timeFormatter;
@property (nonatomic, strong) NSDateFormatter *dateFormatter;
@property (nonatomic, strong) NSTimer *timer;

@end

@implementation ClockOverlayView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.userInteractionEnabled = NO;
        self.translatesAutoresizingMaskIntoConstraints = NO;
        self.layer.cornerRadius = 20.0;
        self.layer.masksToBounds = NO;

        _timeFormatter = [[NSDateFormatter alloc] init];
        _timeFormatter.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];

        _dateFormatter = [[NSDateFormatter alloc] init];
        _dateFormatter.locale = [NSLocale localeWithLocaleIdentifier:@"zh_Hant_TW"];
        _dateFormatter.dateFormat = @"yyyy年M月d日 EEEE";

        _timeLabel = [[UILabel alloc] init];
        _timeLabel.textColor = [UIColor whiteColor];
        _timeLabel.numberOfLines = 1;
        _timeLabel.adjustsFontSizeToFitWidth = YES;
        _timeLabel.minimumScaleFactor = 0.6;
        [self applyDropShadowToLabel:_timeLabel];

        _dateLabel = [[UILabel alloc] init];
        _dateLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.92];
        _dateLabel.numberOfLines = 1;
        _dateLabel.adjustsFontSizeToFitWidth = YES;
        _dateLabel.minimumScaleFactor = 0.7;
        [self applyDropShadowToLabel:_dateLabel];

        _stackView = [[UIStackView alloc] initWithArrangedSubviews:@[_timeLabel, _dateLabel]];
        _stackView.translatesAutoresizingMaskIntoConstraints = NO;
        _stackView.axis = UILayoutConstraintAxisVertical;
        _stackView.spacing = 6.0;
        [self addSubview:_stackView];

        [NSLayoutConstraint activateConstraints:@[
            [_stackView.topAnchor constraintEqualToAnchor:self.topAnchor constant:16.0],
            [_stackView.bottomAnchor constraintEqualToAnchor:self.bottomAnchor constant:-16.0],
            [_stackView.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:24.0],
            [_stackView.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-24.0]
        ]];

        [self applySettings];
    }
    return self;
}

- (void)applyDropShadowToLabel:(UILabel *)label {
    label.layer.shadowColor = [UIColor blackColor].CGColor;
    label.layer.shadowOffset = CGSizeMake(0.0, 2.0);
    label.layer.shadowOpacity = 0.75;
    label.layer.shadowRadius = 6.0;
}

- (void)applySettings {
    SettingsManager *settings = [SettingsManager sharedManager];
    BOOL isPad = (UI_USER_INTERFACE_IDIOM() == UIUserInterfaceIdiomPad);

    CGFloat timeFontSize;
    CGFloat dateFontSize;
    switch (settings.clockSize) {
        case PCFClockSizeSmall:
            timeFontSize = isPad ? 56.0 : 38.0;
            dateFontSize = isPad ? 20.0 : 15.0;
            break;
        case PCFClockSizeMedium:
            timeFontSize = isPad ? 80.0 : 52.0;
            dateFontSize = isPad ? 26.0 : 18.0;
            break;
        case PCFClockSizeLarge:
        default:
            timeFontSize = isPad ? 108.0 : 66.0;
            dateFontSize = isPad ? 32.0 : 21.0;
            break;
    }

    if (settings.showSeconds) {
        timeFontSize *= 0.84;
    }

    self.timeLabel.font = [self timeFontForStyle:settings.clockFontStyle size:timeFontSize];
    self.dateLabel.font = [self dateFontForStyle:settings.clockFontStyle size:dateFontSize];
    self.dateLabel.hidden = !settings.showDateAndWeekday;

    NSTextAlignment alignment = NSTextAlignmentLeft;
    UIStackViewAlignment stackAlign = UIStackViewAlignmentLeading;
    switch (settings.clockPosition) {
        case PCFClockPositionTopRight:
        case PCFClockPositionBottomRight:
            alignment = NSTextAlignmentRight;
            stackAlign = UIStackViewAlignmentTrailing;
            break;
        case PCFClockPositionCenter:
            alignment = NSTextAlignmentCenter;
            stackAlign = UIStackViewAlignmentCenter;
            break;
        case PCFClockPositionTopLeft:
        case PCFClockPositionBottomLeft:
        default:
            alignment = NSTextAlignmentLeft;
            stackAlign = UIStackViewAlignmentLeading;
            break;
    }

    self.timeLabel.textAlignment = alignment;
    self.dateLabel.textAlignment = alignment;
    self.stackView.alignment = stackAlign;

    if (settings.showClockBackdrop) {
        self.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.36];
    } else {
        self.backgroundColor = [UIColor clearColor];
    }

    if (settings.use24HourFormat) {
        self.timeFormatter.dateFormat = settings.showSeconds ? @"HH:mm:ss" : @"HH:mm";
    } else {
        self.timeFormatter.dateFormat = settings.showSeconds ? @"h:mm:ss a" : @"h:mm a";
    }

    [self updateTimeText];
}

- (UIFont *)timeFontForStyle:(PCFClockFontStyle)style size:(CGFloat)size {
    UIFont *font = nil;
    switch (style) {
        case PCFClockFontUltraLight:
            font = [UIFont systemFontOfSize:size weight:UIFontWeightUltraLight];
            break;
        case PCFClockFontMonospace:
            font = [UIFont monospacedDigitSystemFontOfSize:size weight:UIFontWeightLight];
            break;
        case PCFClockFontBold:
            font = [UIFont systemFontOfSize:size weight:UIFontWeightBold];
            break;
        case PCFClockFontSerif:
            font = [UIFont fontWithName:@"Georgia" size:size];
            break;
        case PCFClockFontAvenir:
            font = [UIFont fontWithName:@"AvenirNext-Medium" size:size];
            break;
    }
    return font ?: [UIFont systemFontOfSize:size weight:UIFontWeightLight];
}

- (UIFont *)dateFontForStyle:(PCFClockFontStyle)style size:(CGFloat)size {
    if (style == PCFClockFontSerif) {
        UIFont *serif = [UIFont fontWithName:@"Georgia" size:size];
        if (serif) return serif;
    } else if (style == PCFClockFontAvenir) {
        UIFont *avenir = [UIFont fontWithName:@"AvenirNext-Regular" size:size];
        if (avenir) return avenir;
    }
    return [UIFont systemFontOfSize:size weight:UIFontWeightRegular];
}

- (void)startUpdating {
    [self stopUpdating];
    [self updateTimeText];

    self.timer = [NSTimer timerWithTimeInterval:1.0
                                         target:self
                                       selector:@selector(updateTimeText)
                                       userInfo:nil
                                        repeats:YES];
    [[NSRunLoop mainRunLoop] addTimer:self.timer forMode:NSRunLoopCommonModes];
}

- (void)stopUpdating {
    [self.timer invalidate];
    self.timer = nil;
}

- (void)updateTimeText {
    NSDate *now = [NSDate date];
    self.timeLabel.text = [self.timeFormatter stringFromDate:now];
    if (!self.dateLabel.hidden) {
        self.dateLabel.text = [self.dateFormatter stringFromDate:now];
    }
}

- (void)dealloc {
    [self stopUpdating];
}

@end
