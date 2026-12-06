#import "SettingsViewController.h"
#import "PhotoLibraryManager.h"
#import "SettingsManager.h"

#pragma mark - Generic Option Picker

@interface PCFOptionPickerViewController : UITableViewController
@property (nonatomic, copy) NSArray<NSString *> *options;
@property (nonatomic, assign) NSInteger selectedIndex;
@property (nonatomic, copy) void (^onSelect)(NSInteger index);
@end

@implementation PCFOptionPickerViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    [self.tableView registerClass:[UITableViewCell class] forCellReuseIdentifier:@"OptionCell"];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return (NSInteger)self.options.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"OptionCell" forIndexPath:indexPath];
    cell.textLabel.text = self.options[(NSUInteger)indexPath.row];
    cell.accessoryType = (indexPath.row == self.selectedIndex)
        ? UITableViewCellAccessoryCheckmark
        : UITableViewCellAccessoryNone;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    self.selectedIndex = indexPath.row;
    if (self.onSelect) {
        self.onSelect(indexPath.row);
    }
    [self.navigationController popViewControllerAnimated:YES];
}

@end

#pragma mark - Album Picker

@interface PCFAlbumPickerViewController : UITableViewController
@property (nonatomic, copy) NSArray<PCFAlbumItem *> *albums;
@property (nonatomic, assign) BOOL isLoading;
@end

@implementation PCFAlbumPickerViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"選擇相簿";
    self.isLoading = YES;
    [self loadAlbums];
}

- (void)loadAlbums {
    __weak typeof(self) weakSelf = self;
    [[PhotoLibraryManager sharedManager] fetchAlbumsWithCompletion:^(NSArray<PCFAlbumItem *> *albums) {
        if (!weakSelf) return;
        weakSelf.albums = albums;
        weakSelf.isLoading = NO;
        [weakSelf.tableView reloadData];
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.isLoading ? 1 : (NSInteger)self.albums.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"AlbumCell"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:@"AlbumCell"];
    }

    if (self.isLoading) {
        cell.textLabel.text = @"正在讀取相簿...";
        cell.detailTextLabel.text = nil;
        cell.accessoryType = UITableViewCellAccessoryNone;
        return cell;
    }

    PCFAlbumItem *item = self.albums[(NSUInteger)indexPath.row];
    cell.textLabel.text = item.title;
    cell.detailTextLabel.text = [NSString stringWithFormat:@"%lu 張", (unsigned long)item.photoCount];

    NSString *currentId = [SettingsManager sharedManager].selectedAlbumIdentifier;
    BOOL isSelected = (currentId == nil && item.localIdentifier == nil) ||
                      (currentId != nil && [currentId isEqualToString:item.localIdentifier]);
    cell.accessoryType = isSelected ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (self.isLoading || indexPath.row >= (NSInteger)self.albums.count) return;

    PCFAlbumItem *item = self.albums[(NSUInteger)indexPath.row];
    SettingsManager *settings = [SettingsManager sharedManager];
    settings.selectedAlbumTitle = item.title;
    settings.selectedAlbumIdentifier = item.localIdentifier;
    [self.navigationController popViewControllerAnimated:YES];
}

@end

#pragma mark - Main Settings View Controller

typedef NS_ENUM(NSInteger, PCFSettingsSection) {
    PCFSettingsSectionSlideshow = 0,
    PCFSettingsSectionClock = 1,
    PCFSettingsSectionSystem = 2,
    PCFSettingsSectionCount
};

@implementation SettingsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"相框設定";
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"完成"
                                                                              style:UIBarButtonItemStyleDone
                                                                             target:self
                                                                             action:@selector(dismissSettings)];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.tableView reloadData];
}

- (void)dismissSettings {
    [self dismissViewControllerAnimated:YES completion:nil];
}

#pragma mark - UITableViewDataSource

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return PCFSettingsSectionCount;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    switch (section) {
        case PCFSettingsSectionSlideshow: return @"相簿與輪播";
        case PCFSettingsSectionClock: return @"時鐘與日期";
        case PCFSettingsSectionSystem: return @"系統";
        default: return nil;
    }
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    switch (section) {
        case PCFSettingsSectionSlideshow: return 5;
        case PCFSettingsSectionClock: return 7;
        case PCFSettingsSectionSystem: return 2;
        default: return 0;
    }
}

- (UITableViewCell *)detailCellForTableView:(UITableView *)tableView
                                      title:(NSString *)title
                                     detail:(NSString *)detail {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"DetailCell"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:@"DetailCell"];
    }
    cell.textLabel.text = title;
    cell.detailTextLabel.text = detail;
    cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    cell.accessoryView = nil;
    cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    return cell;
}

- (UITableViewCell *)switchCellForTableView:(UITableView *)tableView
                                      title:(NSString *)title
                                         on:(BOOL)on
                                        tag:(NSInteger)tag {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"SwitchCell"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"SwitchCell"];
    }
    cell.textLabel.text = title;
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    cell.accessoryType = UITableViewCellAccessoryNone;

    UISwitch *toggle = [[UISwitch alloc] init];
    toggle.on = on;
    toggle.tag = tag;
    [toggle addTarget:self action:@selector(handleSwitchChanged:) forControlEvents:UIControlEventValueChanged];
    cell.accessoryView = toggle;
    return cell;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    SettingsManager *s = [SettingsManager sharedManager];

    if (indexPath.section == PCFSettingsSectionSlideshow) {
        switch (indexPath.row) {
            case 0:
                return [self detailCellForTableView:tableView title:@"顯示相簿" detail:s.selectedAlbumTitle];
            case 1:
                return [self detailCellForTableView:tableView
                                              title:@"切換間隔"
                                             detail:[SettingsManager displayNameForInterval:s.slideshowInterval]];
            case 2:
                return [self detailCellForTableView:tableView
                                              title:@"切換動畫"
                                             detail:[SettingsManager displayNameForTransitionStyle:s.transitionStyle]];
            case 3:
                return [self detailCellForTableView:tableView
                                              title:@"照片顯示模式"
                                             detail:[SettingsManager displayNameForPhotoScaleMode:s.photoScaleMode]];
            case 4:
                return [self switchCellForTableView:tableView title:@"隨機順序輪播" on:s.shuffleEnabled tag:100];
        }
    } else if (indexPath.section == PCFSettingsSectionClock) {
        switch (indexPath.row) {
            case 0:
                return [self detailCellForTableView:tableView
                                              title:@"時鐘位置"
                                             detail:[SettingsManager displayNameForClockPosition:s.clockPosition]];
            case 1:
                return [self detailCellForTableView:tableView
                                              title:@"字體風格"
                                             detail:[SettingsManager displayNameForClockFontStyle:s.clockFontStyle]];
            case 2:
                return [self detailCellForTableView:tableView
                                              title:@"字體大小"
                                             detail:[SettingsManager displayNameForClockSize:s.clockSize]];
            case 3:
                return [self switchCellForTableView:tableView title:@"24 小時制" on:s.use24HourFormat tag:200];
            case 4:
                return [self switchCellForTableView:tableView title:@"顯示秒數" on:s.showSeconds tag:201];
            case 5:
                return [self switchCellForTableView:tableView title:@"顯示日期與星期" on:s.showDateAndWeekday tag:202];
            case 6:
                return [self switchCellForTableView:tableView title:@"時鐘半透明底框" on:s.showClockBackdrop tag:203];
        }
    } else if (indexPath.section == PCFSettingsSectionSystem) {
        if (indexPath.row == 0) {
            return [self switchCellForTableView:tableView title:@"螢幕恆亮（防止自動鎖定）" on:s.keepScreenAwake tag:300];
        } else {
            UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"ActionCell"];
            if (!cell) {
                cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"ActionCell"];
            }
            cell.textLabel.text = @"立即重新掃描相簿";
            cell.textLabel.textColor = self.view.tintColor;
            cell.textLabel.textAlignment = NSTextAlignmentCenter;
            cell.accessoryType = UITableViewCellAccessoryNone;
            cell.accessoryView = nil;
            return cell;
        }
    }

    return [[UITableViewCell alloc] init];
}

#pragma mark - UITableViewDelegate

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    SettingsManager *s = [SettingsManager sharedManager];

    if (indexPath.section == PCFSettingsSectionSlideshow) {
        if (indexPath.row == 0) {
            PCFAlbumPickerViewController *picker = [[PCFAlbumPickerViewController alloc] initWithStyle:UITableViewStyleGrouped];
            [self.navigationController pushViewController:picker animated:YES];
        } else if (indexPath.row == 1) {
            NSArray<NSNumber *> *intervals = [SettingsManager availableIntervals];
            NSMutableArray<NSString *> *titles = [NSMutableArray array];
            NSInteger selectedIdx = 2;
            for (NSUInteger i = 0; i < intervals.count; i++) {
                NSTimeInterval val = [intervals[i] doubleValue];
                [titles addObject:[SettingsManager displayNameForInterval:val]];
                if (fabs(val - s.slideshowInterval) < 0.5) {
                    selectedIdx = (NSInteger)i;
                }
            }
            [self pushOptionPickerWithTitle:@"切換間隔"
                                    options:titles
                              selectedIndex:selectedIdx
                                   onSelect:^(NSInteger idx) {
                s.slideshowInterval = [intervals[(NSUInteger)idx] doubleValue];
            }];
        } else if (indexPath.row == 2) {
            NSArray<NSString *> *titles = @[
                [SettingsManager displayNameForTransitionStyle:PCFTransitionCrossfade],
                [SettingsManager displayNameForTransitionStyle:PCFTransitionZoomFade],
                [SettingsManager displayNameForTransitionStyle:PCFTransitionSlide],
                [SettingsManager displayNameForTransitionStyle:PCFTransitionNone]
            ];
            [self pushOptionPickerWithTitle:@"切換動畫"
                                    options:titles
                              selectedIndex:s.transitionStyle
                                   onSelect:^(NSInteger idx) {
                s.transitionStyle = (PCFTransitionStyle)idx;
            }];
        } else if (indexPath.row == 3) {
            NSArray<NSString *> *titles = @[
                [SettingsManager displayNameForPhotoScaleMode:PCFPhotoScaleAspectFitBlur],
                [SettingsManager displayNameForPhotoScaleMode:PCFPhotoScaleAspectFill],
                [SettingsManager displayNameForPhotoScaleMode:PCFPhotoScaleAspectFitBlack]
            ];
            [self pushOptionPickerWithTitle:@"照片顯示模式"
                                    options:titles
                              selectedIndex:s.photoScaleMode
                                   onSelect:^(NSInteger idx) {
                s.photoScaleMode = (PCFPhotoScaleMode)idx;
            }];
        }
    } else if (indexPath.section == PCFSettingsSectionClock) {
        if (indexPath.row == 0) {
            NSArray<NSString *> *titles = @[
                [SettingsManager displayNameForClockPosition:PCFClockPositionBottomLeft],
                [SettingsManager displayNameForClockPosition:PCFClockPositionBottomRight],
                [SettingsManager displayNameForClockPosition:PCFClockPositionTopLeft],
                [SettingsManager displayNameForClockPosition:PCFClockPositionTopRight],
                [SettingsManager displayNameForClockPosition:PCFClockPositionCenter]
            ];
            [self pushOptionPickerWithTitle:@"時鐘位置"
                                    options:titles
                              selectedIndex:s.clockPosition
                                   onSelect:^(NSInteger idx) {
                s.clockPosition = (PCFClockPosition)idx;
            }];
        } else if (indexPath.row == 1) {
            NSArray<NSString *> *titles = @[
                [SettingsManager displayNameForClockFontStyle:PCFClockFontUltraLight],
                [SettingsManager displayNameForClockFontStyle:PCFClockFontMonospace],
                [SettingsManager displayNameForClockFontStyle:PCFClockFontBold],
                [SettingsManager displayNameForClockFontStyle:PCFClockFontSerif],
                [SettingsManager displayNameForClockFontStyle:PCFClockFontAvenir]
            ];
            [self pushOptionPickerWithTitle:@"字體風格"
                                    options:titles
                              selectedIndex:s.clockFontStyle
                                   onSelect:^(NSInteger idx) {
                s.clockFontStyle = (PCFClockFontStyle)idx;
            }];
        } else if (indexPath.row == 2) {
            NSArray<NSString *> *titles = @[
                [SettingsManager displayNameForClockSize:PCFClockSizeSmall],
                [SettingsManager displayNameForClockSize:PCFClockSizeMedium],
                [SettingsManager displayNameForClockSize:PCFClockSizeLarge]
            ];
            [self pushOptionPickerWithTitle:@"字體大小"
                                    options:titles
                              selectedIndex:s.clockSize
                                   onSelect:^(NSInteger idx) {
                s.clockSize = (PCFClockSize)idx;
            }];
        }
    } else if (indexPath.section == PCFSettingsSectionSystem && indexPath.row == 1) {
        [[NSNotificationCenter defaultCenter] postNotificationName:PCFAlbumSelectionDidChangeNotification object:nil];
        [self dismissSettings];
    }
}

- (void)pushOptionPickerWithTitle:(NSString *)title
                          options:(NSArray<NSString *> *)options
                    selectedIndex:(NSInteger)selectedIndex
                         onSelect:(void (^)(NSInteger idx))onSelect {
    PCFOptionPickerViewController *picker = [[PCFOptionPickerViewController alloc] initWithStyle:UITableViewStyleGrouped];
    picker.title = title;
    picker.options = options;
    picker.selectedIndex = selectedIndex;
    picker.onSelect = onSelect;
    [self.navigationController pushViewController:picker animated:YES];
}

- (void)handleSwitchChanged:(UISwitch *)sender {
    SettingsManager *s = [SettingsManager sharedManager];
    switch (sender.tag) {
        case 100: s.shuffleEnabled = sender.on; break;
        case 200: s.use24HourFormat = sender.on; break;
        case 201: s.showSeconds = sender.on; break;
        case 202: s.showDateAndWeekday = sender.on; break;
        case 203: s.showClockBackdrop = sender.on; break;
        case 300: s.keepScreenAwake = sender.on; break;
        default: break;
    }
}

@end
