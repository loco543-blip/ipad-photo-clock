#import "PhotoFrameViewController.h"
#import "ClockOverlayView.h"
#import "PhotoLibraryManager.h"
#import "SettingsManager.h"
#import "SettingsViewController.h"

@interface PhotoFrameViewController ()

@property (nonatomic, strong) UIImageView *backdropImageView;
@property (nonatomic, strong) UIVisualEffectView *blurEffectView;
@property (nonatomic, strong) UIImageView *currentImageView;
@property (nonatomic, strong) UIImageView *nextImageView;

@property (nonatomic, strong) ClockOverlayView *clockView;
@property (nonatomic, strong) NSArray<NSLayoutConstraint *> *clockPositionConstraints;

@property (nonatomic, strong) UIView *controlsContainerView;
@property (nonatomic, strong) UILabel *statusInfoLabel;
@property (nonatomic, strong) UIButton *playPauseButton;

@property (nonatomic, strong) UIView *emptyStateView;
@property (nonatomic, strong) UILabel *emptyStateLabel;
@property (nonatomic, strong) UIButton *emptyActionButton;

@property (nonatomic, strong) NSArray<PHAsset *> *assets;
@property (nonatomic, assign) NSInteger currentIndex;
@property (nonatomic, assign) PHImageRequestID pendingRequestID;
@property (nonatomic, assign) BOOL isPaused;
@property (nonatomic, assign) BOOL controlsVisible;

@property (nonatomic, strong) NSTimer *slideshowTimer;
@property (nonatomic, strong) NSTimer *controlsAutoHideTimer;

@end

@implementation PhotoFrameViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor blackColor];
    self.pendingRequestID = PHInvalidImageRequestID;
    self.currentIndex = -1;

    [self setupPhotoViews];
    [self setupClockView];
    [self setupEmptyStateView];
    [self setupControlsHUD];
    [self setupGestures];

    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(handleSettingsChanged)
                                                 name:PCFSettingsDidChangeNotification
                                               object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(reloadPhotoLibrary)
                                                 name:PCFAlbumSelectionDidChangeNotification
                                               object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(handleDidBecomeActive)
                                                 name:UIApplicationDidBecomeActiveNotification
                                               object:nil];

    [self.clockView startUpdating];
    [self requestPhotosAndStart];
}

- (void)dealloc {
    [self.slideshowTimer invalidate];
    [self.controlsAutoHideTimer invalidate];
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (BOOL)prefersStatusBarHidden {
    return !self.controlsVisible;
}

- (UIStatusBarStyle)preferredStatusBarStyle {
    return UIStatusBarStyleLightContent;
}

- (UIStatusBarAnimation)preferredStatusBarUpdateAnimation {
    return UIStatusBarAnimationFade;
}

#pragma mark - UI Setup

- (void)setupPhotoViews {
    self.backdropImageView = [[UIImageView alloc] initWithFrame:self.view.bounds];
    self.backdropImageView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.backdropImageView.contentMode = UIViewContentModeScaleAspectFill;
    self.backdropImageView.clipsToBounds = YES;
    [self.view addSubview:self.backdropImageView];

    UIBlurEffect *blur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleDark];
    self.blurEffectView = [[UIVisualEffectView alloc] initWithEffect:blur];
    self.blurEffectView.frame = self.view.bounds;
    self.blurEffectView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:self.blurEffectView];

    self.currentImageView = [[UIImageView alloc] initWithFrame:self.view.bounds];
    self.currentImageView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.currentImageView.clipsToBounds = YES;
    [self.view addSubview:self.currentImageView];

    self.nextImageView = [[UIImageView alloc] initWithFrame:self.view.bounds];
    self.nextImageView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.nextImageView.clipsToBounds = YES;
    self.nextImageView.alpha = 0.0;
    [self.view addSubview:self.nextImageView];

    [self applyScaleMode];
}

- (void)setupClockView {
    self.clockView = [[ClockOverlayView alloc] init];
    [self.view addSubview:self.clockView];
    [self updateClockPositionConstraints];
}

- (void)updateClockPositionConstraints {
    if (self.clockPositionConstraints.count > 0) {
        [NSLayoutConstraint deactivateConstraints:self.clockPositionConstraints];
    }

    CGFloat margin = (UI_USER_INTERFACE_IDIOM() == UIUserInterfaceIdiomPad) ? 36.0 : 20.0;
    PCFClockPosition pos = [SettingsManager sharedManager].clockPosition;
    NSMutableArray<NSLayoutConstraint *> *constraints = [NSMutableArray array];

    switch (pos) {
        case PCFClockPositionTopLeft:
            [constraints addObject:[self.clockView.topAnchor constraintEqualToAnchor:self.view.topAnchor constant:margin]];
            [constraints addObject:[self.clockView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:margin]];
            break;
        case PCFClockPositionTopRight:
            [constraints addObject:[self.clockView.topAnchor constraintEqualToAnchor:self.view.topAnchor constant:margin]];
            [constraints addObject:[self.clockView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-margin]];
            break;
        case PCFClockPositionBottomRight:
            [constraints addObject:[self.clockView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor constant:-margin]];
            [constraints addObject:[self.clockView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-margin]];
            break;
        case PCFClockPositionCenter:
            [constraints addObject:[self.clockView.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor]];
            [constraints addObject:[self.clockView.centerYAnchor constraintEqualToAnchor:self.view.centerYAnchor]];
            break;
        case PCFClockPositionBottomLeft:
        default:
            [constraints addObject:[self.clockView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor constant:-margin]];
            [constraints addObject:[self.clockView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:margin]];
            break;
    }

    [constraints addObject:[self.clockView.widthAnchor constraintLessThanOrEqualToAnchor:self.view.widthAnchor constant:-(margin * 2.0)]];

    self.clockPositionConstraints = [constraints copy];
    [NSLayoutConstraint activateConstraints:self.clockPositionConstraints];
}

- (void)setupEmptyStateView {
    self.emptyStateView = [[UIView alloc] init];
    self.emptyStateView.translatesAutoresizingMaskIntoConstraints = NO;
    self.emptyStateView.hidden = YES;
    [self.view addSubview:self.emptyStateView];

    self.emptyStateLabel = [[UILabel alloc] init];
    self.emptyStateLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.emptyStateLabel.textColor = [UIColor colorWithWhite:0.9 alpha:1.0];
    self.emptyStateLabel.font = [UIFont systemFontOfSize:22.0 weight:UIFontWeightMedium];
    self.emptyStateLabel.textAlignment = NSTextAlignmentCenter;
    self.emptyStateLabel.numberOfLines = 0;

    self.emptyActionButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.emptyActionButton.translatesAutoresizingMaskIntoConstraints = NO;
    [self.emptyActionButton setTitle:@"開啟設定 / 重新整理" forState:UIControlStateNormal];
    [self.emptyActionButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.emptyActionButton.titleLabel.font = [UIFont systemFontOfSize:18.0 weight:UIFontWeightSemibold];
    self.emptyActionButton.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.2];
    self.emptyActionButton.layer.cornerRadius = 10.0;
    self.emptyActionButton.contentEdgeInsets = UIEdgeInsetsMake(12.0, 24.0, 12.0, 24.0);
    [self.emptyActionButton addTarget:self action:@selector(handleEmptyActionTapped) forControlEvents:UIControlEventTouchUpInside];

    [self.emptyStateView addSubview:self.emptyStateLabel];
    [self.emptyStateView addSubview:self.emptyActionButton];

    [NSLayoutConstraint activateConstraints:@[
        [self.emptyStateView.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [self.emptyStateView.centerYAnchor constraintEqualToAnchor:self.view.centerYAnchor constant:-40.0],
        [self.emptyStateView.widthAnchor constraintLessThanOrEqualToAnchor:self.view.widthAnchor constant:-64.0],

        [self.emptyStateLabel.topAnchor constraintEqualToAnchor:self.emptyStateView.topAnchor],
        [self.emptyStateLabel.leadingAnchor constraintEqualToAnchor:self.emptyStateView.leadingAnchor],
        [self.emptyStateLabel.trailingAnchor constraintEqualToAnchor:self.emptyStateView.trailingAnchor],

        [self.emptyActionButton.topAnchor constraintEqualToAnchor:self.emptyStateLabel.bottomAnchor constant:20.0],
        [self.emptyActionButton.centerXAnchor constraintEqualToAnchor:self.emptyStateView.centerXAnchor],
        [self.emptyActionButton.bottomAnchor constraintEqualToAnchor:self.emptyStateView.bottomAnchor]
    ]];
}

- (void)setupControlsHUD {
    self.controlsContainerView = [[UIView alloc] init];
    self.controlsContainerView.translatesAutoresizingMaskIntoConstraints = NO;
    self.controlsContainerView.backgroundColor = [UIColor colorWithWhite:0.08 alpha:0.78];
    self.controlsContainerView.layer.cornerRadius = 16.0;
    self.controlsContainerView.alpha = 0.0;
    self.controlsContainerView.hidden = YES;
    [self.view addSubview:self.controlsContainerView];

    self.statusInfoLabel = [[UILabel alloc] init];
    self.statusInfoLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.statusInfoLabel.textColor = [UIColor colorWithWhite:0.92 alpha:1.0];
    self.statusInfoLabel.font = [UIFont systemFontOfSize:15.0 weight:UIFontWeightMedium];
    self.statusInfoLabel.textAlignment = NSTextAlignmentCenter;

    UIButton *prevButton = [self hudButtonWithTitle:@"上一張" action:@selector(showPreviousPhoto)];
    self.playPauseButton = [self hudButtonWithTitle:@"暫停" action:@selector(togglePlayPause)];
    UIButton *nextButton = [self hudButtonWithTitle:@"下一張" action:@selector(showNextPhoto)];
    UIButton *settingsButton = [self hudButtonWithTitle:@"設定" action:@selector(openSettings)];

    UIStackView *buttonStack = [[UIStackView alloc] initWithArrangedSubviews:@[
        prevButton, self.playPauseButton, nextButton, settingsButton
    ]];
    buttonStack.translatesAutoresizingMaskIntoConstraints = NO;
    buttonStack.axis = UILayoutConstraintAxisHorizontal;
    buttonStack.spacing = 12.0;
    buttonStack.distribution = UIStackViewDistributionFillEqually;

    [self.controlsContainerView addSubview:self.statusInfoLabel];
    [self.controlsContainerView addSubview:buttonStack];

    [NSLayoutConstraint activateConstraints:@[
        [self.controlsContainerView.topAnchor constraintEqualToAnchor:self.view.topAnchor constant:32.0],
        [self.controlsContainerView.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [self.controlsContainerView.widthAnchor constraintGreaterThanOrEqualToConstant:360.0],
        [self.controlsContainerView.widthAnchor constraintLessThanOrEqualToAnchor:self.view.widthAnchor constant:-32.0],

        [self.statusInfoLabel.topAnchor constraintEqualToAnchor:self.controlsContainerView.topAnchor constant:12.0],
        [self.statusInfoLabel.leadingAnchor constraintEqualToAnchor:self.controlsContainerView.leadingAnchor constant:16.0],
        [self.statusInfoLabel.trailingAnchor constraintEqualToAnchor:self.controlsContainerView.trailingAnchor constant:-16.0],

        [buttonStack.topAnchor constraintEqualToAnchor:self.statusInfoLabel.bottomAnchor constant:10.0],
        [buttonStack.leadingAnchor constraintEqualToAnchor:self.controlsContainerView.leadingAnchor constant:14.0],
        [buttonStack.trailingAnchor constraintEqualToAnchor:self.controlsContainerView.trailingAnchor constant:-14.0],
        [buttonStack.bottomAnchor constraintEqualToAnchor:self.controlsContainerView.bottomAnchor constant:-14.0],
        [buttonStack.heightAnchor constraintEqualToConstant:40.0]
    ]];
}

- (UIButton *)hudButtonWithTitle:(NSString *)title action:(SEL)action {
    UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
    [btn setTitle:title forState:UIControlStateNormal];
    [btn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    btn.titleLabel.font = [UIFont systemFontOfSize:16.0 weight:UIFontWeightSemibold];
    btn.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.16];
    btn.layer.cornerRadius = 10.0;
    [btn addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return btn;
}

- (void)setupGestures {
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleScreenTapped:)];
    tap.cancelsTouchesInView = NO;
    [self.view addGestureRecognizer:tap];

    UISwipeGestureRecognizer *swipeLeft = [[UISwipeGestureRecognizer alloc] initWithTarget:self action:@selector(showNextPhoto)];
    swipeLeft.direction = UISwipeGestureRecognizerDirectionLeft;
    [self.view addGestureRecognizer:swipeLeft];

    UISwipeGestureRecognizer *swipeRight = [[UISwipeGestureRecognizer alloc] initWithTarget:self action:@selector(showPreviousPhoto)];
    swipeRight.direction = UISwipeGestureRecognizerDirectionRight;
    [self.view addGestureRecognizer:swipeRight];
}

#pragma mark - Photo Library & Slideshow

- (void)requestPhotosAndStart {
    __weak typeof(self) weakSelf = self;
    [[PhotoLibraryManager sharedManager] requestAuthorizationWithCompletion:^(BOOL granted) {
        if (!weakSelf) return;
        if (granted) {
            [weakSelf reloadPhotoLibrary];
        } else {
            [weakSelf showEmptyStateWithMessage:@"尚未取得相簿存取權限\n請至「設定 > 隱私權 > 照片」允許「時光相框」存取相簿。"
                                    buttonTitle:@"前往系統設定"];
        }
    }];
}

- (void)reloadPhotoLibrary {
    SettingsManager *settings = [SettingsManager sharedManager];
    __weak typeof(self) weakSelf = self;
    [[PhotoLibraryManager sharedManager] fetchPhotoAssetsForAlbumIdentifier:settings.selectedAlbumIdentifier
                                                                    shuffle:settings.shuffleEnabled
                                                                 completion:^(NSArray<PHAsset *> *assets) {
        if (!weakSelf) return;
        weakSelf.assets = assets;
        weakSelf.currentIndex = -1;

        if (assets.count == 0) {
            [weakSelf stopSlideshowTimer];
            weakSelf.currentImageView.image = nil;
            weakSelf.backdropImageView.image = nil;
            [weakSelf showEmptyStateWithMessage:@"目前選擇的相簿中沒有照片\n請點擊下方按鈕切換其他相簿。"
                                    buttonTitle:@"開啟設定"];
            [weakSelf updateHUDStatusLabel];
            return;
        }

        weakSelf.emptyStateView.hidden = YES;
        [weakSelf showPhotoAtIndex:0 direction:1 animated:NO];
        if (!weakSelf.isPaused) {
            [weakSelf restartSlideshowTimer];
        }
    }];
}

- (void)showEmptyStateWithMessage:(NSString *)message buttonTitle:(NSString *)buttonTitle {
    self.emptyStateLabel.text = message;
    [self.emptyActionButton setTitle:buttonTitle forState:UIControlStateNormal];
    self.emptyStateView.hidden = NO;
}

- (void)handleEmptyActionTapped {
    PHAuthorizationStatus status = [PHPhotoLibrary authorizationStatus];
    if (status == PHAuthorizationStatusDenied || status == PHAuthorizationStatusRestricted) {
        NSURL *url = [NSURL URLWithString:UIApplicationOpenSettingsURLString];
        if (url && [[UIApplication sharedApplication] canOpenURL:url]) {
            [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
        }
    } else {
        [self openSettings];
    }
}

- (CGSize)optimalTargetImageSize {
    CGFloat scale = [UIScreen mainScreen].scale;
    CGSize boundsSize = self.view.bounds.size;
    CGFloat maxSide = MAX(boundsSize.width, boundsSize.height) * scale;
    maxSide = MIN(MAX(maxSide, 1024.0), 2048.0);
    return CGSizeMake(maxSide, maxSide);
}

- (void)showPhotoAtIndex:(NSInteger)index direction:(NSInteger)direction animated:(BOOL)animated {
    if (self.assets.count == 0) return;

    NSInteger count = (NSInteger)self.assets.count;
    NSInteger normalizedIndex = ((index % count) + count) % count;
    self.currentIndex = normalizedIndex;
    [self updateHUDStatusLabel];

    PHAsset *asset = self.assets[(NSUInteger)normalizedIndex];
    if (self.pendingRequestID != PHInvalidImageRequestID) {
        [[PhotoLibraryManager sharedManager] cancelImageRequest:self.pendingRequestID];
        self.pendingRequestID = PHInvalidImageRequestID;
    }

    __weak typeof(self) weakSelf = self;
    self.pendingRequestID = [[PhotoLibraryManager sharedManager] loadImageForAsset:asset
                                                                        targetSize:[self optimalTargetImageSize]
                                                                        completion:^(UIImage * _Nullable image) {
        if (!weakSelf || !image) return;
        weakSelf.pendingRequestID = PHInvalidImageRequestID;
        [weakSelf transitionToImage:image direction:direction animated:animated];
    }];
}

- (void)transitionToImage:(UIImage *)image direction:(NSInteger)direction animated:(BOOL)animated {
    PCFTransitionStyle style = [SettingsManager sharedManager].transitionStyle;
    BOOL useBlurBackdrop = ([SettingsManager sharedManager].photoScaleMode == PCFPhotoScaleAspectFitBlur);

    if (!animated || style == PCFTransitionNone || self.currentImageView.image == nil) {
        self.currentImageView.image = image;
        self.currentImageView.alpha = 1.0;
        self.currentImageView.transform = CGAffineTransformIdentity;
        if (useBlurBackdrop) {
            self.backdropImageView.image = image;
        }
        return;
    }

    UIImageView *incoming = self.nextImageView;
    UIImageView *outgoing = self.currentImageView;

    incoming.image = image;
    incoming.frame = self.view.bounds;
    incoming.transform = CGAffineTransformIdentity;

    if (useBlurBackdrop) {
        [UIView transitionWithView:self.backdropImageView
                          duration:0.9
                           options:UIViewAnimationOptionTransitionCrossDissolve
                        animations:^{
            self.backdropImageView.image = image;
        } completion:nil];
    }

    if (style == PCFTransitionCrossfade) {
        incoming.alpha = 0.0;
        [self.view insertSubview:incoming aboveSubview:outgoing];
        [UIView animateWithDuration:1.0
                              delay:0.0
                            options:UIViewAnimationOptionCurveEaseInOut
                         animations:^{
            incoming.alpha = 1.0;
            outgoing.alpha = 0.0;
        } completion:^(BOOL finished) {
            [self finishTransitionWithIncoming:incoming outgoing:outgoing];
        }];
    } else if (style == PCFTransitionZoomFade) {
        incoming.alpha = 0.0;
        incoming.transform = CGAffineTransformMakeScale(1.06, 1.06);
        [self.view insertSubview:incoming aboveSubview:outgoing];
        [UIView animateWithDuration:1.1
                              delay:0.0
                            options:UIViewAnimationOptionCurveEaseOut
                         animations:^{
            incoming.alpha = 1.0;
            incoming.transform = CGAffineTransformIdentity;
            outgoing.alpha = 0.0;
        } completion:^(BOOL finished) {
            [self finishTransitionWithIncoming:incoming outgoing:outgoing];
        }];
    } else if (style == PCFTransitionSlide) {
        CGFloat width = self.view.bounds.size.width;
        CGFloat offset = (direction >= 0) ? width : -width;
        incoming.alpha = 1.0;
        incoming.transform = CGAffineTransformMakeTranslation(offset, 0.0);
        [self.view insertSubview:incoming aboveSubview:outgoing];
        [UIView animateWithDuration:0.65
                              delay:0.0
                            options:UIViewAnimationOptionCurveEaseInOut
                         animations:^{
            incoming.transform = CGAffineTransformIdentity;
            outgoing.transform = CGAffineTransformMakeTranslation(-offset * 0.35, 0.0);
            outgoing.alpha = 0.4;
        } completion:^(BOOL finished) {
            [self finishTransitionWithIncoming:incoming outgoing:outgoing];
        }];
    }
}

- (void)finishTransitionWithIncoming:(UIImageView *)incoming outgoing:(UIImageView *)outgoing {
    outgoing.image = nil;
    outgoing.alpha = 0.0;
    outgoing.transform = CGAffineTransformIdentity;

    self.currentImageView = incoming;
    self.nextImageView = outgoing;
}

#pragma mark - Timers & Controls

- (void)restartSlideshowTimer {
    [self stopSlideshowTimer];
    if (self.isPaused || self.assets.count <= 1) return;

    NSTimeInterval interval = [SettingsManager sharedManager].slideshowInterval;
    self.slideshowTimer = [NSTimer scheduledTimerWithTimeInterval:interval
                                                           target:self
                                                         selector:@selector(advanceSlideshow)
                                                         userInfo:nil
                                                          repeats:YES];
}

- (void)stopSlideshowTimer {
    [self.slideshowTimer invalidate];
    self.slideshowTimer = nil;
}

- (void)advanceSlideshow {
    if (self.assets.count <= 1) return;
    [self showPhotoAtIndex:self.currentIndex + 1 direction:1 animated:YES];
}

- (void)showNextPhoto {
    if (self.assets.count == 0) return;
    [self showPhotoAtIndex:self.currentIndex + 1 direction:1 animated:YES];
    if (!self.isPaused) {
        [self restartSlideshowTimer];
    }
    if (self.controlsVisible) {
        [self resetControlsAutoHideTimer];
    }
}

- (void)showPreviousPhoto {
    if (self.assets.count == 0) return;
    [self showPhotoAtIndex:self.currentIndex - 1 direction:-1 animated:YES];
    if (!self.isPaused) {
        [self restartSlideshowTimer];
    }
    if (self.controlsVisible) {
        [self resetControlsAutoHideTimer];
    }
}

- (void)togglePlayPause {
    self.isPaused = !self.isPaused;
    [self.playPauseButton setTitle:(self.isPaused ? @"繼續播放" : @"暫停") forState:UIControlStateNormal];
    if (self.isPaused) {
        [self stopSlideshowTimer];
    } else {
        [self restartSlideshowTimer];
    }
    [self updateHUDStatusLabel];
    [self resetControlsAutoHideTimer];
}

- (void)handleScreenTapped:(UITapGestureRecognizer *)gesture {
    CGPoint location = [gesture locationInView:self.view];
    if (self.controlsVisible && CGRectContainsPoint(self.controlsContainerView.frame, location)) {
        return;
    }
    [self setControlsVisible:!self.controlsVisible animated:YES];
}

- (void)setControlsVisible:(BOOL)visible animated:(BOOL)animated {
    _controlsVisible = visible;
    [self setNeedsStatusBarAppearanceUpdate];

    if (visible) {
        [self updateHUDStatusLabel];
        self.controlsContainerView.hidden = NO;
        [self resetControlsAutoHideTimer];
    } else {
        [self.controlsAutoHideTimer invalidate];
        self.controlsAutoHideTimer = nil;
    }

    NSTimeInterval duration = animated ? 0.25 : 0.0;
    [UIView animateWithDuration:duration animations:^{
        self.controlsContainerView.alpha = visible ? 1.0 : 0.0;
    } completion:^(BOOL finished) {
        if (!self.controlsVisible) {
            self.controlsContainerView.hidden = YES;
        }
    }];
}

- (void)resetControlsAutoHideTimer {
    [self.controlsAutoHideTimer invalidate];
    self.controlsAutoHideTimer = [NSTimer scheduledTimerWithTimeInterval:6.0
                                                                  target:self
                                                                selector:@selector(autoHideControls)
                                                                userInfo:nil
                                                                 repeats:NO];
}

- (void)autoHideControls {
    [self setControlsVisible:NO animated:YES];
}

- (void)updateHUDStatusLabel {
    SettingsManager *settings = [SettingsManager sharedManager];
    NSString *albumName = settings.selectedAlbumTitle;
    if (self.assets.count > 0 && self.currentIndex >= 0) {
        NSString *stateText = self.isPaused ? @"已暫停" : [SettingsManager displayNameForInterval:settings.slideshowInterval];
        self.statusInfoLabel.text = [NSString stringWithFormat:@"%@  (%ld / %lu)  •  %@",
                                     albumName,
                                     (long)(self.currentIndex + 1),
                                     (unsigned long)self.assets.count,
                                     stateText];
    } else {
        self.statusInfoLabel.text = albumName;
    }
}

#pragma mark - Settings & Lifecycle

- (void)openSettings {
    [self.controlsAutoHideTimer invalidate];
    SettingsViewController *settingsVC = [[SettingsViewController alloc] initWithStyle:UITableViewStyleGrouped];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:settingsVC];
    nav.modalPresentationStyle = UIModalPresentationFormSheet;
    [self presentViewController:nav animated:YES completion:nil];
}

- (void)applyScaleMode {
    PCFPhotoScaleMode mode = [SettingsManager sharedManager].photoScaleMode;
    UIViewContentMode contentMode = (mode == PCFPhotoScaleAspectFill)
        ? UIViewContentModeScaleAspectFill
        : UIViewContentModeScaleAspectFit;

    self.currentImageView.contentMode = contentMode;
    self.nextImageView.contentMode = contentMode;

    BOOL showBlur = (mode == PCFPhotoScaleAspectFitBlur);
    self.backdropImageView.hidden = !showBlur;
    self.blurEffectView.hidden = !showBlur;
    if (showBlur && self.currentImageView.image) {
        self.backdropImageView.image = self.currentImageView.image;
    }
}

- (void)handleSettingsChanged {
    [self.clockView applySettings];
    [self updateClockPositionConstraints];
    [self applyScaleMode];
    [self updateHUDStatusLabel];
    if (!self.isPaused) {
        [self restartSlideshowTimer];
    }
}

- (void)handleDidBecomeActive {
    if (self.assets.count == 0) {
        [self requestPhotosAndStart];
    } else if (!self.isPaused && !self.slideshowTimer) {
        [self restartSlideshowTimer];
    }
}

@end
