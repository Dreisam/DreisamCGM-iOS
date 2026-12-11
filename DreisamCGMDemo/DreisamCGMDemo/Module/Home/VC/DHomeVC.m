//
//  DHomeVC.m
//  DreisamCGMDemo
//
//  Created by List on 2025/12/18.
//

#import "DHomeVC.h"
#import "DQrCodeSacnVC.h"
#import "NSDate+XTDate.h"
#import "MJExtension.h"
#import "DLoginVC.h"
#import "DNavVC.h"
#import "AppDelegate.h"

// Warm-up window after device activation: within 1 hour the glucose value is not shown, a Warm-up countdown is displayed instead.
// Fixed at 60 minutes, matching the SDK default DefaultWarmUpTimeLen(60).
// Note: the SDK uses a configurable warmupMinutes (can be overridden by "warmup_minutes" in the license),
// so if a license is ever configured with a value other than 60, this constant must be updated too, otherwise the countdown and the data filtering will misalign.
static const NSTimeInterval kWarmUpDuration = 60 * 60;

@interface DHomeVC ()
@property (nonatomic, strong) UIView *headerContainer;      // tableHeaderView container (glucose card + status card)
@property (nonatomic, strong) UIView *glucoseCard;          // main card (shared by the glucose value and the status panel)
@property (nonatomic, strong) UILabel *deviceNumberLabel;   // device number: centered at the top of the glucose card
@property (nonatomic, strong) UILabel *trendLabel;          // trend arrow
@property (nonatomic, strong) UILabel *glucoseValueLabel;   // glucose value
@property (nonatomic, strong) UILabel *glucoseUnitLabel;    // unit mmol/L (cleared during Warm-up)
@property (nonatomic, strong) UILabel *glucoseTimeLabel;    // glucose timestamp
@property (nonatomic, strong) UIView *statusContainer;      // status container (3 minute state / Real Bluetooth status / Sync / Signal)
// 4 rows of the status panel: _buildStatusPanel builds them once, a refresh only updates content (text/color/indicator) and never rebuilds them
@property (nonatomic, strong) UIView *connectItem;   // 3 minute state
@property (nonatomic, strong) UIView *bleItem;       // Real Bluetooth status
@property (nonatomic, strong) UIView *syncItem;      // Sync
@property (nonatomic, strong) UIView *signalItem;    // Signal

// data written by SDK callbacks (real data, read and rendered directly by _refreshStatusPanel)
@property (nonatomic, copy) NSString *dataSyncText;    // data sync progress (value of the Sync row, prefixed with "Data sync:")
@property (nonatomic, copy) NSString *rssiText;        // signal strength (value of the Signal row, prefixed with "Bluetooth rssi:")
@property (nonatomic, copy, nullable) NSString *deviceNumber;    // device number (SN), shown at the top of the glucose card

// Set to YES after finishDevice succeeds, which suppresses every _refreshStatusPanel refresh.
// Reason: DreisamCGM devices run an "active disconnect -> reconnect after 2s" stress loop; finishDevice only marks the
// lifecycle as ended on the backend and the BLE reconnect loop keeps running. After clearDeviceAllData forces "--", the reconnect callback would overwrite it back to Connecting/Connected.
@property (nonatomic, assign) BOOL deviceFinished;

// Warm-up period: within kWarmUpDuration after device activation the glucose value is hidden and a countdown is shown instead
@property (nonatomic, assign) NSTimeInterval activationTimestamp;       // device activation time (Unix seconds), 0 = no device connected yet
@property (nonatomic, strong, nullable) DreisamGlucoseModel *latestGlucoseModel;  // latest glucose reading (used to restore the value immediately after Warm-up ends)
@property (nonatomic, strong, nullable) NSTimer *warmUpTimer;           // Warm-up countdown timer (1s)

@property (nonatomic, strong) UITableView *baseTableView;
@property (nonatomic, strong) NSMutableArray <DreisamGlucoseModel *>*glucoseAry;
@end

@implementation DHomeVC

- (NSMutableArray *)glucoseAry{
    if (!_glucoseAry) {
        _glucoseAry = [NSMutableArray array];
    }
    return _glucoseAry;
}

- (void)dealloc {
    [_warmUpTimer invalidate];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Home";
    self.view.backgroundColor = [UIColor d_bgColor];

    [self setupTableView];

    // Build the tableHeaderView (glucose card + status card inside one container, sized by the internal constraints)
    [self buildTableHeader];

    [self loadCachedGlucose];

    [self setupNavigationItems];

    [self initDreisamSDK];
}

#pragma mark - Setup

- (void)setupTableView {
    // code-only tableView filling the whole screen
    _baseTableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    _baseTableView.delegate = self;
    _baseTableView.dataSource = self;
    _baseTableView.rowHeight = 64;
    _baseTableView.backgroundColor = [UIColor d_bgColor];
    _baseTableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    _baseTableView.translatesAutoresizingMaskIntoConstraints = NO;
    _baseTableView.showsVerticalScrollIndicator = NO;
    _baseTableView.contentInset = UIEdgeInsetsMake(0, 0, 24, 0);
    [self.view addSubview:_baseTableView];

    [NSLayoutConstraint activateConstraints:@[
        [_baseTableView.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [_baseTableView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [_baseTableView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [_baseTableView.bottomAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.bottomAnchor],
    ]];
}

// Load the locally cached glucose data and refresh the glucose card and the list
- (void)loadCachedGlucose {
    NSMutableArray *ary = [[NSUserDefaults standardUserDefaults] objectForKey:BLE_My_Glucose_Ary_Key];
    self.glucoseAry = [DreisamGlucoseModel mj_objectArrayWithKeyValuesArray:ary];
    // The activation time is provided by deviceInfoReadyCallback on every connection sync, so no cache read here
    [self refreshGlucoseDisplay];
    [_baseTableView reloadData];
}

- (void)setupNavigationItems {
    UIButton *moreBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    [moreBtn setTitle:@"More" forState:UIControlStateNormal];
    moreBtn.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    moreBtn.tintColor = [UIColor d_primaryColor];
    [moreBtn addTarget:self action:@selector(deleteDevice) forControlEvents:UIControlEventTouchUpInside];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithCustomView:moreBtn];

    UIButton *sendBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    [sendBtn setTitle:@"Send log" forState:UIControlStateNormal];
    sendBtn.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    sendBtn.tintColor = [UIColor d_primaryColor];
    [sendBtn addTarget:(AppDelegate *)[UIApplication sharedApplication].delegate action:@selector(sendLog) forControlEvents:UIControlEventTouchUpInside];
    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithCustomView:sendBtn];
}

#pragma mark - Header

- (void)buildTableHeader {
    CGFloat w = [UIScreen mainScreen].bounds.size.width;
    CGFloat pad = 16;
    // The header height is hard-coded instead of being calculated by Auto Layout: simple and stable, no "fitting resolves to 0" black box.
    // Content: device number badge (~22) + glucose area (~84) + status card-in-card (~133) + spacing and card padding = about 320
    self.headerContainer = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 320)];
    self.headerContainer.backgroundColor = [UIColor clearColor];
    // Assigning tableHeaderView is deferred to viewDidLayoutSubviews:
    // at viewDidLoad time _baseTableView still has a width of 0, and assigning it there makes
    // UITableView add an internal UIView-Encapsulated-Layout-Width==0 constraint to headerView,
    // which immediately conflicts with the inner Required horizontal constraints (width==50, -(6)-, trailing-16, ...)
    // and produces a pile of "Unable to simultaneously satisfy constraints" warnings that break the layout.

    // ===== main card: the glucose value and the status panel share one rounded card =====
    self.glucoseCard = [[UIView alloc] init];
    self.glucoseCard.backgroundColor = [UIColor d_cardBgColor];
    self.glucoseCard.layer.cornerRadius = 20;
    self.glucoseCard.layer.shadowColor = [UIColor colorWithWhite:0 alpha:0.08].CGColor;
    self.glucoseCard.layer.shadowOpacity = 1;
    self.glucoseCard.layer.shadowOffset = CGSizeMake(0, 4);
    self.glucoseCard.layer.shadowRadius = 16;
    self.glucoseCard.translatesAutoresizingMaskIntoConstraints = NO;
    [self.headerContainer addSubview:self.glucoseCard];

    // ---- device number: light orange capsule badge centered at the top (width fits the text) ----
    UIView *deviceBadge = [[UIView alloc] init];
    deviceBadge.backgroundColor = [UIColor d_primaryLightColor];
    deviceBadge.layer.cornerRadius = 11;
    deviceBadge.layer.masksToBounds = YES;
    deviceBadge.translatesAutoresizingMaskIntoConstraints = NO;
    [self.glucoseCard addSubview:deviceBadge];

    self.deviceNumberLabel = [UILabel new];
    self.deviceNumberLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    self.deviceNumberLabel.textColor = [UIColor d_primaryDarkColor];
    self.deviceNumberLabel.textAlignment = NSTextAlignmentCenter;
    self.deviceNumberLabel.numberOfLines = 1;
    self.deviceNumberLabel.text = @"";
    self.deviceNumberLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [deviceBadge addSubview:self.deviceNumberLabel];

    // ---- glucose content (trend + big number + unit + time, centered as a whole) ----
    UIView *glucoseContent = [[UIView alloc] init];
    glucoseContent.backgroundColor = [UIColor clearColor];
    glucoseContent.translatesAutoresizingMaskIntoConstraints = NO;
    [self.glucoseCard addSubview:glucoseContent];

    self.trendLabel = [UILabel new];
    self.trendLabel.font = [UIFont systemFontOfSize:40 weight:UIFontWeightBold];
    self.trendLabel.textColor = [UIColor d_primaryColor];
    self.trendLabel.textAlignment = NSTextAlignmentCenter;
    self.trendLabel.text = @"→";
    self.trendLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [glucoseContent addSubview:self.trendLabel];

    self.glucoseValueLabel = [UILabel new];
    self.glucoseValueLabel.font = [UIFont systemFontOfSize:56 weight:UIFontWeightBold];
    self.glucoseValueLabel.textColor = [UIColor d_textPrimaryColor];
    self.glucoseValueLabel.text = @"--";
    self.glucoseValueLabel.adjustsFontSizeToFitWidth = YES;
    self.glucoseValueLabel.minimumScaleFactor = 0.5;
    self.glucoseValueLabel.textAlignment = NSTextAlignmentCenter;
    self.glucoseValueLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [glucoseContent addSubview:self.glucoseValueLabel];

    // unit: normally "mmol/L", cleared during Warm-up (Warm-up has no unit)
    self.glucoseUnitLabel = [UILabel new];
    self.glucoseUnitLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
    self.glucoseUnitLabel.textColor = [UIColor d_textSecondaryColor];
    self.glucoseUnitLabel.text = @"mmol/L";
    self.glucoseUnitLabel.textAlignment = NSTextAlignmentCenter;
    self.glucoseUnitLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [glucoseContent addSubview:self.glucoseUnitLabel];

    self.glucoseTimeLabel = [UILabel new];
    self.glucoseTimeLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    self.glucoseTimeLabel.textColor = [UIColor d_textSecondaryColor];
    self.glucoseTimeLabel.text = @"--:--:--";
    self.glucoseTimeLabel.textAlignment = NSTextAlignmentCenter;
    self.glucoseTimeLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [glucoseContent addSubview:self.glucoseTimeLabel];

    // ---- status area: light gray rounded "card-in-card", which already separates the sections (no hard divider needed) ----
    self.statusContainer = [[UIView alloc] init];
    self.statusContainer.backgroundColor = [UIColor d_colorWithHex:0xF7F8FA];
    self.statusContainer.layer.cornerRadius = 14;
    self.statusContainer.layer.masksToBounds = YES;
    self.statusContainer.translatesAutoresizingMaskIntoConstraints = NO;
    [self.glucoseCard addSubview:self.statusContainer];

    [NSLayoutConstraint activateConstraints:@[
        // main card (the whole card) - the height is fixed by headerContainer, glucoseCard just sticks to the top/bottom/left/right padding
        [self.glucoseCard.topAnchor constraintEqualToAnchor:self.headerContainer.topAnchor constant:12],
        [self.glucoseCard.leadingAnchor constraintEqualToAnchor:self.headerContainer.leadingAnchor constant:pad],
        [self.glucoseCard.trailingAnchor constraintEqualToAnchor:self.headerContainer.trailingAnchor constant:-pad],
        [self.glucoseCard.bottomAnchor constraintEqualToAnchor:self.headerContainer.bottomAnchor constant:-12],

        // device number badge: centered at the top, width driven by the text (12pt padding on both sides)
        [deviceBadge.topAnchor constraintEqualToAnchor:self.glucoseCard.topAnchor constant:14],
        [deviceBadge.centerXAnchor constraintEqualToAnchor:self.glucoseCard.centerXAnchor],
        [deviceBadge.heightAnchor constraintEqualToConstant:22],
        [self.deviceNumberLabel.leadingAnchor constraintEqualToAnchor:deviceBadge.leadingAnchor constant:12],
        [self.deviceNumberLabel.trailingAnchor constraintEqualToAnchor:deviceBadge.trailingAnchor constant:-12],
        [self.deviceNumberLabel.centerYAnchor constraintEqualToAnchor:deviceBadge.centerYAnchor],

        // glucose content as a whole: horizontally centered (the top is pushed down from the badge so the badge reads as independent from the glucose area)
        [glucoseContent.centerXAnchor constraintEqualToAnchor:self.glucoseCard.centerXAnchor],
        [glucoseContent.topAnchor constraintEqualToAnchor:deviceBadge.bottomAnchor constant:24],
        [glucoseContent.leadingAnchor constraintGreaterThanOrEqualToAnchor:self.glucoseCard.leadingAnchor constant:20],
        [glucoseContent.trailingAnchor constraintLessThanOrEqualToAnchor:self.glucoseCard.trailingAnchor constant:-20],

        // first row: trend + glucose value + unit (same row, horizontally centered as a whole)
        [self.trendLabel.topAnchor constraintEqualToAnchor:glucoseContent.topAnchor],
        [self.trendLabel.widthAnchor constraintEqualToConstant:50],
        [self.trendLabel.heightAnchor constraintEqualToConstant:64],

        [self.glucoseValueLabel.leadingAnchor constraintEqualToAnchor:self.trendLabel.trailingAnchor constant:6],
        [self.glucoseValueLabel.firstBaselineAnchor constraintEqualToAnchor:self.trendLabel.firstBaselineAnchor constant:-4],
        [self.glucoseValueLabel.heightAnchor constraintEqualToConstant:64],

        [self.glucoseUnitLabel.leadingAnchor constraintEqualToAnchor:self.glucoseValueLabel.trailingAnchor constant:6],
        [self.glucoseUnitLabel.firstBaselineAnchor constraintEqualToAnchor:self.glucoseValueLabel.firstBaselineAnchor constant:-16],
        [self.glucoseUnitLabel.heightAnchor constraintGreaterThanOrEqualToConstant:22],
        [self.glucoseUnitLabel.trailingAnchor constraintEqualToAnchor:glucoseContent.trailingAnchor],

        [self.trendLabel.leadingAnchor constraintEqualToAnchor:glucoseContent.leadingAnchor],

        // second row: timestamp, on its own centered line
        [self.glucoseTimeLabel.topAnchor constraintEqualToAnchor:self.glucoseValueLabel.bottomAnchor constant:4],
        [self.glucoseTimeLabel.centerXAnchor constraintEqualToAnchor:glucoseContent.centerXAnchor],
        [self.glucoseTimeLabel.leadingAnchor constraintGreaterThanOrEqualToAnchor:glucoseContent.leadingAnchor],
        [self.glucoseTimeLabel.trailingAnchor constraintLessThanOrEqualToAnchor:glucoseContent.trailingAnchor],
        [self.glucoseTimeLabel.bottomAnchor constraintEqualToAnchor:glucoseContent.bottomAnchor],

        // status card-in-card: pinned to the bottom of the card, 14pt from both sides
        [self.statusContainer.topAnchor constraintEqualToAnchor:glucoseContent.bottomAnchor constant:14],
        [self.statusContainer.leadingAnchor constraintEqualToAnchor:self.glucoseCard.leadingAnchor constant:14],
        [self.statusContainer.trailingAnchor constraintEqualToAnchor:self.glucoseCard.trailingAnchor constant:-14],
        // key point: bottom is pinned directly to card bottom -14. The header is fixed at 320 high,
        // so statusContainer has a deterministic available height, with no ambiguity about space distribution.
        [self.statusContainer.bottomAnchor constraintEqualToAnchor:self.glucoseCard.bottomAnchor constant:-14],
    ]];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    // _baseTableView now has the correct width, so assigning tableHeaderView here no longer triggers
    // the conflict between UIView-Encapsulated-Layout-Width==0 and the inner Required horizontal constraints.
    // The nil check makes sure it is assigned only once, so the header is not reset on every layout pass.
    if (_baseTableView.tableHeaderView == nil && self.headerContainer != nil) {
        _baseTableView.tableHeaderView = self.headerContainer;
    }
    // The header height is already hard-coded to 320, no systemLayoutSizeFitting recalculation needed.
    // Only shadowPath has to be updated.
    self.glucoseCard.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:self.glucoseCard.bounds cornerRadius:20].CGPath;
}

// Subview tags inside a status panel item (looked up on reuse: value label / indicator container)
static const NSInteger kStatusValueTag = 9001;
static const NSInteger kStatusIndicatorTag = 9002;

// Create one status row item: title + value + leading indicator container (an empty shell; the dot/spinner is filled in by _updateItem).
// Items are created only once; a refresh only changes the value text and the indicator content, never rebuilds them.
- (UIView *)_statusItemWithTitle:(NSString *)title {
    UIView *item = [[UIView alloc] init];

    // indicator container: switching between dot and spinner only swaps a subview inside the container, the item layout stays untouched
    UIView *indicator = [[UIView alloc] init];
    indicator.tag = kStatusIndicatorTag;
    indicator.translatesAutoresizingMaskIntoConstraints = NO;
    [item addSubview:indicator];

    UILabel *titleL = [[UILabel alloc] init];
    titleL.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
    titleL.textColor = [UIColor d_textTertiaryColor];
    titleL.text = title;
    // defensive scaling: long titles shrink slightly instead of being truncated at a fixed equal width
    titleL.adjustsFontSizeToFitWidth = YES;
    titleL.minimumScaleFactor = 0.85;
    // force no stretching: the label width equals its intrinsic width, hugging the left edge, leaving the right side blank
    // (the default 250 would be stretched by trailing<= up to the right edge of the item, which looks "right-aligned")
    [titleL setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    [titleL setContentCompressionResistancePriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
    titleL.translatesAutoresizingMaskIntoConstraints = NO;
    [item addSubview:titleL];

    UILabel *valueL = [[UILabel alloc] init];
    valueL.tag = kStatusValueTag;
    valueL.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    valueL.textColor = [UIColor d_textPrimaryColor];
    valueL.numberOfLines = 1;
    valueL.adjustsFontSizeToFitWidth = YES;
    valueL.minimumScaleFactor = 0.65;
    valueL.textAlignment = NSTextAlignmentLeft;
    valueL.lineBreakMode = NSLineBreakByTruncatingTail;
    // force no stretching: the value label width equals its intrinsic width, hugging the left edge
    [valueL setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    // compression resistance lowered to Low: when the cell is narrow, prefer scaling the text (adjustsFontSizeToFitWidth) over truncating it
    [valueL setContentCompressionResistancePriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
    valueL.translatesAutoresizingMaskIntoConstraints = NO;
    [item addSubview:valueL];

    NSLayoutConstraint *valueBottomLoose = [valueL.bottomAnchor constraintLessThanOrEqualToAnchor:item.bottomAnchor constant:-2];
    NSLayoutConstraint *valueBottomTight = [valueL.bottomAnchor constraintEqualToAnchor:item.bottomAnchor constant:-2];
    valueBottomTight.priority = UILayoutPriorityDefaultHigh - 1; // flexible: hug the bottom when there is room, no conflict when there is not

    [NSLayoutConstraint activateConstraints:@[
        [item.heightAnchor constraintGreaterThanOrEqualToConstant:36],
        // top row: dot + Title
        // key point: the indicator size is strictly fixed at 20x20 (equal width, not >=).
        // Previously >=20 with no upper bound let Auto Layout resolve indicator.trailing to 22~30,
        // which pushed title/value.leading = indicator.trailing+6 right to 28~36, shifting the labels to the right.
        // Once fixed, titleL/valueL.leading is always item.leading + 26 = the same left edge in every cell.
        [indicator.leadingAnchor constraintEqualToAnchor:item.leadingAnchor],
        [indicator.centerYAnchor constraintEqualToAnchor:titleL.centerYAnchor],
        [indicator.widthAnchor constraintEqualToConstant:20],
        [indicator.heightAnchor constraintEqualToConstant:20],
        // 2px top padding for titleL: lets the 20x20 spinner stay inside item.top after being centered on titleL centerY
        [titleL.topAnchor constraintEqualToAnchor:item.topAnchor constant:2],
        [titleL.leadingAnchor constraintEqualToAnchor:indicator.trailingAnchor constant:6],
        // no trailing constraint on titleL: its width is fully determined by intrinsic content + hugging=Required, hugging the left edge.
        // Previously trailing<= sometimes stretched the label to the right edge of the cell, which looked "right-aligned".
        // Long title overflow is handled by compressionResistance=DefaultLow + adjustsFontSizeToFitWidth.

        // value: left edge aligned with the title (indicator.trailing + 6 = 26), keeping all 4 views on the same left edge.
        // Likewise no trailing constraint, the width relies entirely on intrinsic content + hugging=Required to hug the left edge.
        // Long value overflow is handled by adjustsFontSizeToFitWidth + minimumScaleFactor 0.65.
        [valueL.leadingAnchor constraintEqualToAnchor:indicator.trailingAnchor constant:6],
        [valueL.topAnchor constraintEqualToAnchor:titleL.bottomAnchor constant:6],
        valueBottomLoose,
        valueBottomTight,
    ]];
    return item;
}

// Build one status row container: the left and right items have equal width, each pinned to the row top, bottoms force-aligned (Required).
// This way the row height is strictly determined by the taller item, and Auto Layout can no longer resolve it to 0 and truncate the values.
- (UIView *)_statusRowWithLeft:(UIView *)left right:(UIView *)right {
    UIView *row = [[UIView alloc] init];
    row.translatesAutoresizingMaskIntoConstraints = NO;
    left.translatesAutoresizingMaskIntoConstraints = NO;
    right.translatesAutoresizingMaskIntoConstraints = NO;
    [row addSubview:left];
    [row addSubview:right];

    [NSLayoutConstraint activateConstraints:@[
        [left.topAnchor constraintEqualToAnchor:row.topAnchor],
        [left.leadingAnchor constraintEqualToAnchor:row.leadingAnchor],
        [left.bottomAnchor constraintEqualToAnchor:row.bottomAnchor],

        [right.topAnchor constraintEqualToAnchor:row.topAnchor],
        [right.leadingAnchor constraintEqualToAnchor:left.trailingAnchor constant:10],
        [right.trailingAnchor constraintEqualToAnchor:row.trailingAnchor],
        [right.bottomAnchor constraintEqualToAnchor:row.bottomAnchor],
        [right.widthAnchor constraintEqualToAnchor:left.widthAnchor],
    ]];
    return row;
}

// Build the status panel once: 4 items + 2 rows + divider + all constraints.
// Executed only on the first refresh; later refreshes only update content (see _updateItem) and never rebuild.
- (void)_buildStatusPanel {
    self.connectItem = [self _statusItemWithTitle:@"3 minute state"];
    self.bleItem = [self _statusItemWithTitle:@"Bluetooth status"];
    self.syncItem = [self _statusItemWithTitle:@"Sync"];
    self.signalItem = [self _statusItemWithTitle:@"Signal"];

    // One plain UIView container per row, the two items split the width by constraints,
    // no StackView at all, pure constraint control with predictable behavior.
    UIView *row1 = [self _statusRowWithLeft:self.connectItem right:self.bleItem];

    UIView *innerSep = [[UIView alloc] init];
    innerSep.backgroundColor = [UIColor d_borderColor];
    innerSep.translatesAutoresizingMaskIntoConstraints = NO;

    UIView *row2 = [self _statusRowWithLeft:self.syncItem right:self.signalItem];

    [self.statusContainer addSubview:row1];
    [self.statusContainer addSubview:innerSep];
    [self.statusContainer addSubview:row2];

    // -- inside the container: row1 / divider / row2 stacked vertically; padding around the container edges (the container itself has the light gray rounded background) --
    const CGFloat kGap = 6;
    NSMutableArray *verticalConstraints = [NSMutableArray arrayWithArray:@[
        [row1.topAnchor constraintEqualToAnchor:self.statusContainer.topAnchor constant:10],
        [row1.leadingAnchor constraintEqualToAnchor:self.statusContainer.leadingAnchor constant:12],
        [row1.trailingAnchor constraintEqualToAnchor:self.statusContainer.trailingAnchor constant:-12],

        [innerSep.topAnchor constraintEqualToAnchor:row1.bottomAnchor constant:kGap],
        [innerSep.leadingAnchor constraintEqualToAnchor:self.statusContainer.leadingAnchor constant:12],
        [innerSep.trailingAnchor constraintEqualToAnchor:self.statusContainer.trailingAnchor constant:-12],
        [innerSep.heightAnchor constraintEqualToConstant:1 / UIScreen.mainScreen.scale],

        [row2.topAnchor constraintEqualToAnchor:innerSep.bottomAnchor constant:kGap],
        [row2.leadingAnchor constraintEqualToAnchor:self.statusContainer.leadingAnchor constant:12],
        [row2.trailingAnchor constraintEqualToAnchor:self.statusContainer.trailingAnchor constant:-12],
    ]];

    // bottom of row2: it should stick to container bottom -10 (a 750 priority preference), but if the content is not tall enough,
    // white space is allowed - that is better than a Required constraint that conflicts and truncates the content.
    NSLayoutConstraint *row2PinBottom = [row2.bottomAnchor constraintEqualToAnchor:self.statusContainer.bottomAnchor constant:-10];
    row2PinBottom.priority = UILayoutPriorityDefaultHigh;
    [verticalConstraints addObject:row2PinBottom];

    [NSLayoutConstraint activateConstraints:verticalConstraints];
}

// Update one row item: only the value text + the indicator content (dot <-> spinner), the item layout is untouched
- (void)_updateItem:(UIView *)item value:(NSString *)value dotColor:(UIColor *)dotColor spinner:(BOOL)spinner {
    UILabel *valueL = (UILabel *)[item viewWithTag:kStatusValueTag];
    valueL.text = value;

    // swap the subview inside the indicator container: spinner or dot (different types, so it must be replaced; the container constraints are unaffected)
    UIView *indicator = [item viewWithTag:kStatusIndicatorTag];
    for (UIView *v in indicator.subviews) {
        [v removeFromSuperview];
    }
    if (spinner) {
        UIActivityIndicatorView *sp = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleGray];
        sp.color = dotColor;
        sp.hidesWhenStopped = NO;
        [sp startAnimating];
        sp.translatesAutoresizingMaskIntoConstraints = NO;
        [indicator addSubview:sp];
        // the spinner is intrinsically 20x20 and fills the indicator -> its right edge matches the indicator right edge (aligned with the dot right edge)
        [NSLayoutConstraint activateConstraints:@[
            [sp.trailingAnchor constraintEqualToAnchor:indicator.trailingAnchor],
            [sp.centerYAnchor constraintEqualToAnchor:indicator.centerYAnchor],
        ]];
    } else {
        UIView *dot = [[UIView alloc] init];
        dot.backgroundColor = dotColor;
        dot.layer.cornerRadius = 4;
        dot.translatesAutoresizingMaskIntoConstraints = NO;
        [indicator addSubview:dot];
        // the 8x8 dot is pinned to the indicator right edge (coinciding with the spinner right edge) -> titleL.leading stays fixed
        [NSLayoutConstraint activateConstraints:@[
            [dot.trailingAnchor constraintEqualToAnchor:indicator.trailingAnchor],
            [dot.centerYAnchor constraintEqualToAnchor:indicator.centerYAnchor],
            [dot.widthAnchor constraintEqualToConstant:8],
            [dot.heightAnchor constraintEqualToConstant:8],
        ]];
    }
}

// Refresh the status panel: build it once on first entry (_buildStatusPanel), afterwards only update the text/color/indicator of the 4 rows, never rebuild the UI.
// Bluetooth state: whatever the state callback reports is displayed (including business states such as UnDeviceExpire that are only reported and never written to state).
// Other scenarios (initial entry / data callback / clearing data) go through the convenience methods below, which fall back to the SDK bleManage.state.
- (void)_refreshStatusPanelWithState:(DreisamEnumState)bleState {
    if (self.deviceFinished) return;   // device lifecycle already finished, no more refreshes (prevents the SDK 2s reconnect loop from overwriting it)
    if (self.statusContainer.subviews.count == 0) {
        [self _buildStatusPanel];
    }

    // Status text is mapped directly from the enum.
    // 3 minute state: Connecting while connecting; Verification failed when authentication fails;
    // disconnect (active disconnect state=Unknown / passive disconnect Disconnect) shows Disconnect; everything else counts as connected
    NSString *connectText = @"Connected";
    if (bleState == DreisamEnumStateIndicateLoading) {
        connectText = @"Connecting";
    } else if (bleState == DreisamEnumStateAuthenticationFailure) {
        connectText = @"Verification failed";
    } else if (bleState == DreisamEnumStateDisconnect || bleState == DreisamEnumStateUnknown) {
        connectText = @"Disconnect";
    }

    // connection state (3 minute state): spinner (orange) while connecting, gray dot when disconnected, green dot otherwise
    BOOL threeMinLoading = (bleState == DreisamEnumStateIndicateLoading);
    BOOL threeMinDisconnected = (bleState == DreisamEnumStateDisconnect || bleState == DreisamEnumStateUnknown);
    UIColor *threeMinColor = threeMinLoading ? [UIColor d_primaryColor]
                            : threeMinDisconnected ? [UIColor d_textTertiaryColor]
                            : [UIColor d_successColor];
    [self _updateItem:self.connectItem value:connectText dotColor:threeMinColor spinner:threeMinLoading];

    // Real Bluetooth status: IndicateLoading is the SDK "no data for 3 minutes" fallback state,
    // it is only meaningful for the 3 minute state row (Connecting + spinner) and does not represent the real Bluetooth state.
    // So the refresh is skipped here and the label keeps the last real state, never polluted by IndicateLoading.
    if (bleState != DreisamEnumStateIndicateLoading) {
        NSString *bleText = @"--";
        switch (bleState) {
            case DreisamEnumStateConnected:       bleText = @"Connected";  break;
            case DreisamEnumStateDisconnect:      bleText = @"Disconnect"; break;
            case DreisamEnumBleStatePoweredOn:    bleText = @"On";         break;
            case DreisamEnumBleStatePoweredOff:   bleText = @"Off";        break;
            case DreisamEnumBleStateUnauthorized: bleText = @"Unauthorized"; break;
            case DreisamEnumStateUnDeviceExpire:  bleText = @"Device Expire"; break;
            default: break; // other business states (login/token, etc.) are unrelated to Bluetooth -> "--"
        }
        BOOL connected = (bleState == DreisamEnumStateConnected);
        UIColor *bleColor = connected ? [UIColor d_successColor] : [UIColor d_primaryColor];
        [self _updateItem:self.bleItem value:bleText dotColor:bleColor spinner:NO];
    }

    // dataSyncText/rssiText hold real data written by SDK callbacks (progress / signal value),
    // but they carry the "Data sync:" / "Bluetooth rssi:" prefixes, so strip them and keep only the numeric part.
    NSString * (^strip)(NSString *, NSArray<NSString *> *) = ^NSString *(NSString *raw, NSArray<NSString *> *prefixes) {
        if (raw.length == 0) return @"--";
        NSString *s = raw;
        for (NSString *p in prefixes) {
            if ([s hasPrefix:p]) s = [[s substringFromIndex:p.length] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        }
        return s.length > 0 ? s : @"--";
    };

    NSString *syncText = strip(self.dataSyncText ?: @"",
                               @[@"Data sync：", @"Data sync:"]);
    NSString *rssiText = strip(self.rssiText ?: @"",
                               @[@"Bluetooth rssi：", @"Bluetooth rssi:", @"rssi：", @"rssi:"]);

    [self _updateDeviceBadge];

    [self _updateItem:self.syncItem value:syncText dotColor:[UIColor d_warningColor] spinner:NO];
    [self _updateItem:self.signalItem value:rssiText dotColor:[UIColor d_warningColor] spinner:NO];
}

// device number: shown in the capsule badge at the top of the glucose card (cleared when empty)
- (void)_updateDeviceBadge {
    NSString *deviceNumber = self.deviceNumber ?: @"";
    if (deviceNumber.length == 0) {
        self.deviceNumberLabel.text = @"";
        return;
    }
    NSMutableAttributedString *attr = [[NSMutableAttributedString alloc] initWithString:deviceNumber];
    [attr addAttribute:NSFontAttributeName value:[UIFont systemFontOfSize:13 weight:UIFontWeightSemibold] range:NSMakeRange(0, deviceNumber.length)];
    [attr addAttribute:NSKernAttributeName value:@(1.0) range:NSMakeRange(0, deviceNumber.length)];
    self.deviceNumberLabel.attributedText = attr;
}

// convenience refresh: scenarios where the state did not change (initial entry / data callback / clearing data) read the current SDK state as fallback
- (void)_refreshStatusPanel {
    if (self.deviceFinished) return;   // device lifecycle already finished, no more refreshes (prevents the SDK 2s reconnect loop from overwriting it)
    [self _refreshStatusPanelWithState:DreisamLibManage.shareLib.bleManage.state];
}

// Refresh the device number (SN): called after login / scanning to add a device, re-reads it from local storage.
// Bluetooth state is not stored here - the SDK bleManage.state is the source of truth and is read directly.
- (void)refreshDeviceNumber {
    // Only trust the device SN (deviceModel stored on login/bind success).
    // Do not fall back to reading BLE_My_User_Login_Key - that key stores whatever was entered at login (token/activation code),
    // displaying it would be misleading (previously the badge showed the token when bindDevice succeeded but the SN was not ready yet).
    // Show nothing when there is no valid SN, and refresh once the login/bind success callback stores the deviceModel.
    NSString *deviceNumber = nil;
    NSData *da = [[NSUserDefaults standardUserDefaults] objectForKey:BLE_My_Device_Model_key];
    if (da) {
        DreisamDeviceModel *m = [DreisamDeviceModel mj_objectWithKeyValues:[da mj_JSONObject]];
        deviceNumber = m.device_sn;
    }

    self.deviceNumber = deviceNumber;
    [self refreshStatusOnMain];
}

- (void)deleteDevice{

    __weak typeof(self)weakSelf = self;
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:nil message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    [alert addAction:[UIAlertAction actionWithTitle:@"Add Device" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {

        if ([[NSUserDefaults standardUserDefaults] objectForKey:BLE_My_Device_Model_key]) {
            [ListHub showText:@"Existing devices" maskBackgroudEdit:YES];
            return;
        }

        DQrCodeSacnVC *vc = [DQrCodeSacnVC new];
        vc.isAddDevice = YES;
        vc.codeCompletion = ^(NSString * _Nonnull code) {
            [weakSelf refreshDeviceNumber];
        };
        [self.navigationController pushViewController:vc animated:YES];
    }]];

    [alert addAction:[UIAlertAction actionWithTitle:@"Log out" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
        [weakSelf logOut];
    }]];

    [alert addAction:[UIAlertAction actionWithTitle:@"Finish device" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {

        // Finishing the device unbinds it permanently: ask for confirmation before doing anything
        UIAlertController *confirmAlert = [UIAlertController alertControllerWithTitle:@"Finish device"
                                                                              message:@"The device will be permanently unbound after finishing and cannot be recovered. Continue?"
                                                                       preferredStyle:UIAlertControllerStyleAlert];
        [confirmAlert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
        [confirmAlert addAction:[UIAlertAction actionWithTitle:@"Finish" style:UIAlertActionStyleDestructive handler:^(UIAlertAction * _Nonnull action) {

            [DreisamLibManage.shareLib.bleManage finishDeviceSuccessCallback:^{
                [ListHub showText:@"operation succeeded" maskBackgroudEdit:YES];
                [weakSelf clearDeviceAllData];
                // suppress later state-callback refreshes: the SDK "disconnect -> 2s reconnect" stress loop does not stop after finishDevice,
                // without this suppression the status panel would be overwritten back to Connecting/Connected by the reconnect callbacks
                weakSelf.deviceFinished = YES;
            } errorCallback:^(NSInteger code, NSString *msg) {
                [ListHub showText:@"operation failure" maskBackgroudEdit:YES];
            }];

        }]];

        // present after the action sheet has been dismissed
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.25 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [weakSelf presentViewController:confirmAlert animated:YES completion:nil];
        });

    }]];

    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];

    // present the alert
    [self presentViewController:alert animated:YES completion:nil];

}

#pragma mark ------ DreisamLib
- (void)initDreisamSDK{

    __weak typeof(self)weakSelf = self;

    ////init SDK (license read from DreisamLicense.pem)
    DreisamBuilderParam *builder = DreisamBuilderParam.new;
    builder.region = @"test";
    builder.license = [self licenseFromPEMNamed:@"DreisamLicense"];
    [[DreisamLibManage shareLib] initSDKBuilderParam:builder];
    [DreisamLibManage.shareLib connectLogMsgCallback:^(NSString * _Nonnull logMsg) {
//        NSLog(@"%@",logMsg);
    }];

    // Data sync / realtime glucose callbacks: registered in one shared place.
    // Must be registered after initSDKBuilderParam: - bleManage is created during init,
    // calling [DreisamLibManage shareLib].bleManage earlier returns nil and every callback would be lost.
    [self setupCommonCallbacks];

    NSString *token = [[NSUserDefaults standardUserDefaults] objectForKey:BLE_My_User_Login_Key];
    [DreisamLibManage.shareLib loginAccessToken:token callback:^(DreisamEnumState state, DreisamDeviceModel * _Nonnull deviceModel) {
        if (state==DreisamEnumStateLoginSucceed) {
            [ListHub hide];
            [ListHub showText:@"login succeed" maskBackgroudEdit:YES];

            // Only handle the device when the account actually has a bound device (device_sn is the device id):
            // without a device id there is nothing to store and nothing to connect to.
            // Connection state changes are handled by connectBleStateWithExceptionEventCallback.
            if (deviceModel.device_sn.length > 0) {

                // login returns the device model, which can be used to display the name and so on
                NSData *jsonData = [[deviceModel mj_keyValues] mj_JSONData];
                if (jsonData) {
                    [[NSUserDefaults standardUserDefaults] setObject:jsonData forKey:BLE_My_Device_Model_key];
                    [[NSUserDefaults standardUserDefaults] synchronize];

                    // state also comes from the SDK source of truth: after login the connection state is driven by callbacks, only refresh the device number here
                    [weakSelf refreshDeviceNumber];
                    [weakSelf refreshStatusOnMain];
                }

                [DreisamLibManage.shareLib.bleManage connectDeviceCallback:^(DreisamEnumState state) {

                }];
            }
        }else{
            [ListHub showText:@"login failure" maskBackgroudEdit:YES];
        }
    }];

    /// Set the data and status callbacks
    [[DreisamLibManage shareLib].bleManage connectBleStateWithExceptionEventCallback:^(DreisamEnumState state) {
        [weakSelf handleBleStateChanged:state];
    }];
}

// Bluetooth / business state callback: toast + refresh device number + refresh status panel.
// Two extra state branches: token expired -> logout, device expired -> clear data.
- (void)handleBleStateChanged:(DreisamEnumState)state {
    __weak typeof(self)weakSelf = self;

    // device number: re-read from local storage
    [self refreshDeviceNumber];

    if (state == DreisamEnumStateConnected) {
        [self requestRssiUpdate];
    } else if (state == DreisamEnumStateAuthenticationFailure) {
        [ListHub showText:@"Verification failed" maskBackgroudEdit:YES];
    } else if (state == DreisamEnumStateTokenInvalid || state == DreisamEnumStateTokenExpiration) {
        [self logOut];
    } else if (state == DreisamEnumStateUnDeviceExpire) {
        [ListHub showText:@"Device Expire" maskBackgroudEdit:YES];
        [self clearDeviceAllData];
    }

    // state refresh: use the latest state reported by the callback directly (including business states such as UnDeviceExpire that never write to state)
    dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf _refreshStatusPanelWithState:state]; });
}

// Data sync + realtime glucose callbacks: registered in one place to avoid duplication
- (void)setupCommonCallbacks {
    __weak typeof(self)weakSelf = self;

    // Device info (including the activation time): the only data source for the Warm-up decision
    [[DreisamLibManage shareLib].bleManage deviceInfoReadyCallback:^(DreisamDeviceInfoModel *info) {
        [weakSelf updateActivationTime:info.deviceActivationTime];
    }];

    [[DreisamLibManage shareLib].bleManage dataSyncStartCallback:^(int totalCount){
        [weakSelf updateDataSyncText:@"Data sync：0％"];
    }];

    [[DreisamLibManage shareLib].bleManage dataSyncProgressCallback:^(int progress) {
        NSLog(@"dataSyncProgressCallback = %d",progress);
        [weakSelf updateDataSyncText:[NSString stringWithFormat:@"Data sync：%d％",progress]];
    }];

    [[DreisamLibManage shareLib].bleManage dataSyncCompleteCallback:^(NSArray<DreisamGlucoseModel *> *glucoseModelAry) {
        [weakSelf updateDataSyncText:@"Data sync：100％"];
        [weakSelf setGlucoseTitleFrom:glucoseModelAry.lastObject];   // set
        [weakSelf saveGlucoseAry:glucoseModelAry];                   // save
    }];

    [[DreisamLibManage shareLib].bleManage realTimeDataCallBack:^(DreisamGlucoseModel *glucoseModel) {
        [weakSelf updateDataSyncText:@"Data sync：100％"];
        [weakSelf setGlucoseTitleFrom:glucoseModel];                 // set
        [weakSelf saveGlucoseAry:[NSArray arrayWithObject:glucoseModel]];  // save
        [weakSelf requestRssiUpdate];
    }];
}

// Update the sync progress (Sync row) and refresh the status panel
- (void)updateDataSyncText:(NSString *)text {
    self.dataSyncText = text;
    [self refreshStatusOnMain];
}

// SDK callbacks may arrive on a background thread, always hop to the main thread to refresh the status panel
- (void)refreshStatusOnMain {
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf _refreshStatusPanel]; });
}

// Read the RSSI and refresh it into the status panel (called after a successful connection / every realtime reading)
- (void)requestRssiUpdate {
    __weak typeof(self) weakSelf = self;
    [[DreisamLibManage shareLib].bleManage getRSSICallback:^(NSNumber *rssi) {
        weakSelf.rssiText = [NSString stringWithFormat:@"Bluetooth rssi：%@",rssi.stringValue];
        [weakSelf refreshStatusOnMain];
    }];
}

// Read the license from DreisamLicense.pem in the bundle: the file content is the license string itself, trimmed of leading/trailing whitespace and newlines.
// The demo code does not hard-code the license string.
- (NSString *)licenseFromPEMNamed:(NSString *)fileName {
    NSString *path = [[NSBundle mainBundle] pathForResource:fileName ofType:@"pem"];
    if (!path.length) return @"";
    NSString *content = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil];
    return [content stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}


#pragma mark ----UITableViewDelegate
-(NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section{
    return self.glucoseAry.count;
}

static const NSInteger kGlucoseCardTag  = 2001;
static const NSInteger kGlucoseValueTag = 2002;
static const NSInteger kGlucoseUnitTag  = 2003;
static const NSInteger kGlucoseTimeTag  = 2004;

-(UITableViewCell*)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath{
    static NSString *ID = @"glucoseCellID";

    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:ID];
    if (!cell) {
        cell = [self _buildGlucoseCellWithReuseIdentifier:ID];
    }

    DreisamGlucoseModel *model = self.glucoseAry[indexPath.row];

    UIView *card = [cell.contentView viewWithTag:kGlucoseCardTag];
    card.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:card.bounds cornerRadius:14].CGPath;

    UILabel *valL = (UILabel *)[card viewWithTag:kGlucoseValueTag];
    valL.text = model.glucose;

    UILabel *timeL = (UILabel *)[card viewWithTag:kGlucoseTimeTag];
    timeL.text = [model.createTime toTimeStrWithDateFormat:@"yyyy-MM-dd HH:mm:ss"];

    return cell;
}

// Create the glucose cell for the first time: card + value / unit / time labels. On reuse only the text is updated, nothing is rebuilt.
- (UITableViewCell *)_buildGlucoseCellWithReuseIdentifier:(NSString *)identifier {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:identifier];
    cell.backgroundColor = [UIColor clearColor];
    cell.selectionStyle = UITableViewCellSelectionStyleNone;

    UIView *card = [[UIView alloc] init];
    card.tag = kGlucoseCardTag;
    card.backgroundColor = [UIColor d_cardBgColor];
    card.layer.cornerRadius = 14;
    card.layer.shadowColor = [UIColor colorWithWhite:0 alpha:0.05].CGColor;
    card.layer.shadowOpacity = 1;
    card.layer.shadowOffset = CGSizeMake(0, 2);
    card.layer.shadowRadius = 8;
    card.translatesAutoresizingMaskIntoConstraints = NO;
    [cell.contentView addSubview:card];

    UILabel *valL = [[UILabel alloc] init];
    valL.tag = kGlucoseValueTag;
    valL.font = [UIFont systemFontOfSize:22 weight:UIFontWeightBold];
    valL.textColor = [UIColor d_textPrimaryColor];
    valL.translatesAutoresizingMaskIntoConstraints = NO;
    [card addSubview:valL];

    UILabel *unitL = [[UILabel alloc] init];
    unitL.tag = kGlucoseUnitTag;
    unitL.font = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
    unitL.textColor = [UIColor d_textSecondaryColor];
    unitL.text = @"mmol/L";
    unitL.translatesAutoresizingMaskIntoConstraints = NO;
    [card addSubview:unitL];

    UILabel *timeL = [[UILabel alloc] init];
    timeL.tag = kGlucoseTimeTag;
    timeL.font = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
    timeL.textColor = [UIColor d_textTertiaryColor];
    timeL.textAlignment = NSTextAlignmentRight;
    timeL.translatesAutoresizingMaskIntoConstraints = NO;
    [card addSubview:timeL];

    [NSLayoutConstraint activateConstraints:@[
        [card.topAnchor constraintEqualToAnchor:cell.contentView.topAnchor constant:4],
        [card.leadingAnchor constraintEqualToAnchor:cell.contentView.leadingAnchor constant:16],
        [card.trailingAnchor constraintEqualToAnchor:cell.contentView.trailingAnchor constant:-16],
        [card.bottomAnchor constraintEqualToAnchor:cell.contentView.bottomAnchor constant:-4],

        // glucose value: strictly centered on the Y axis of the card
        [valL.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:18],
        [valL.centerYAnchor constraintEqualToAnchor:card.centerYAnchor],

        // unit mmol/L: baseline-aligned with the bottom of the glucose value line (baseline looks more natural) and kept inside the card bottom
        [unitL.leadingAnchor constraintEqualToAnchor:valL.trailingAnchor constant:4],
        [unitL.firstBaselineAnchor constraintEqualToAnchor:valL.firstBaselineAnchor constant:0],
        [unitL.bottomAnchor constraintLessThanOrEqualToAnchor:card.bottomAnchor constant:-8],

        // timestamp: also strictly centerY (same horizontal midline as the glucose value), right aligned
        [timeL.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-18],
        [timeL.centerYAnchor constraintEqualToAnchor:card.centerYAnchor],
        [timeL.leadingAnchor constraintGreaterThanOrEqualToAnchor:unitL.trailingAnchor constant:8],
    ]];

    return cell;
}

// Save glucose data: write the dict to disk + push the model into the in-memory array, so no re-read is needed after writing
- (void)saveGlucoseAry:(NSArray *)glucoseAry{
    NSMutableArray *ary = [NSMutableArray arrayWithArray:[[NSUserDefaults standardUserDefaults] objectForKey:BLE_My_Glucose_Ary_Key]];

    for (DreisamGlucoseModel *m in glucoseAry) {
        [ary insertObject:[m mj_keyValues] atIndex:0];
        [self.glucoseAry insertObject:m atIndex:0];
    }

    [[NSUserDefaults standardUserDefaults] setObject:[NSArray arrayWithArray:ary] forKey:BLE_My_Glucose_Ary_Key];
    [[NSUserDefaults standardUserDefaults] synchronize];

    [self.baseTableView reloadData];
}

// Push the latest glucose reading into the glucose card. SDK callbacks may arrive on a background thread, so always refresh the UI on the main thread.
// The actual rendering is delegated to refreshGlucoseDisplay: even if data arrives during Warm-up, no value is shown.
- (void)setGlucoseTitleFrom:(DreisamGlucoseModel *)model{
    dispatch_async(dispatch_get_main_queue(), ^{
        self.latestGlucoseModel = model;
        [self refreshGlucoseDisplay];
    });
}

#pragma mark - Warm-up

// Device activation time received: keep it in memory + refresh immediately (decides whether to enter the Warm-up countdown).
// The SDK reports it on every device connection sync, so it is not persisted.
- (void)updateActivationTime:(NSString *)timestamp {
    NSTimeInterval t = timestamp.doubleValue;
    if (t <= 0) return;

    self.activationTimestamp = t;
    [self refreshGlucoseDisplay];
}

// Remaining Warm-up seconds: <=0 means the Warm-up period is over (or the activation time is unknown)
- (NSTimeInterval)warmUpRemainingSeconds {
    if (self.activationTimestamp <= 0) return 0;

    NSTimeInterval elapsed = [NSDate date].timeIntervalSince1970 - self.activationTimestamp;
    if (elapsed < 0) elapsed = 0;              // device clock is ahead: count from 0 so the countdown never exceeds 1 hour
    if (elapsed >= kWarmUpDuration) return 0;

    return kWarmUpDuration - elapsed;
}

// Single exit point for rendering the glucose card: show Warm-up + countdown during the Warm-up period, otherwise show the latest value
- (void)refreshGlucoseDisplay {
    NSTimeInterval remain = [self warmUpRemainingSeconds];

    if (remain > 0) {
        [self startWarmUpTimerIfNeeded];

        self.trendLabel.text = @"⏳";
        self.glucoseValueLabel.font = [UIFont systemFontOfSize:34 weight:UIFontWeightBold];
        self.glucoseValueLabel.text = @"Warm-up";
        self.glucoseUnitLabel.text = @"";
        self.glucoseTimeLabel.text = [NSString stringWithFormat:@"%02ld:%02ld",
                                      (long)(remain / 60), (long)((NSInteger)remain % 60)];
        return;
    }

    [self stopWarmUpTimer];

    self.glucoseValueLabel.font = [UIFont systemFontOfSize:56 weight:UIFontWeightBold];
    self.glucoseUnitLabel.text = @"mmol/L";

    DreisamGlucoseModel *model = self.latestGlucoseModel ?: self.glucoseAry.firstObject;
    if (model) {
        self.trendLabel.text = [self getTrendStrWithTrend:model.trend];
        self.glucoseValueLabel.text = model.glucose;
        self.glucoseTimeLabel.text = [model.createTime toTimeStrWithDateFormat:@"HH:mm:ss"];
    } else {
        self.trendLabel.text = @"→";
        self.glucoseValueLabel.text = @"--";
        self.glucoseTimeLabel.text = @"--:--:--";
    }
}

// Refresh the countdown every second during Warm-up; when it hits zero, refreshGlucoseDisplay stops the timer and restores the value
- (void)startWarmUpTimerIfNeeded {
    if (self.warmUpTimer) return;

    __weak typeof(self)weakSelf = self;
    self.warmUpTimer = [NSTimer scheduledTimerWithTimeInterval:1 repeats:YES block:^(NSTimer *timer) {
        [weakSelf refreshGlucoseDisplay];
    }];
}

- (void)stopWarmUpTimer {
    if (!self.warmUpTimer) return;
    [self.warmUpTimer invalidate];
    self.warmUpTimer = nil;
}

// Clear all Warm-up related state: called when switching devices / logging out / finishing the lifecycle
- (void)resetWarmUpState {
    self.activationTimestamp = 0;
    self.latestGlucoseModel = nil;
    [self stopWarmUpTimer];
}

- (NSString *)getTrendStrWithTrend:(NSString *)trend{
    if (trend.length==0) {
        return @"";
    }
    NSDictionary *dic = @{@"15":@"↑",
                          @"20":@"↓",
                          @"1":@"→",
                          @"5":@"↗︎",
                          @"10":@"↘︎",
    };

    NSString *tren = dic[trend];
    if(!tren){
        tren = @"→";
    }
    return tren;
}

- (void)logOut{
    [[NSUserDefaults standardUserDefaults] setObject:nil forKey:BLE_My_User_Login_Key];
    [[NSUserDefaults standardUserDefaults] setObject:nil forKey:BLE_My_Glucose_Ary_Key];
    [[NSUserDefaults standardUserDefaults] setObject:nil forKey:BLE_My_Device_Model_key];
    [[NSUserDefaults standardUserDefaults] synchronize];

    [self resetWarmUpState];

    [DreisamLibManage.shareLib logout];

    [self backToLogin];
}

// Clear local data and go back to the login page (shared by delete device / logout)
- (void)backToLogin {
    [ListHub showLoadingText:nil maskBackgroudEdit:NO showForever:YES];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [ListHub hide];
        AppDelegate *app = (AppDelegate *)[UIApplication sharedApplication].delegate;
        app.window.rootViewController = [[DNavVC alloc] initWithRootViewController:[DLoginVC new]];
    });
}

- (void)clearDeviceAllData{
    [self resetWarmUpState];

    [[NSUserDefaults standardUserDefaults] setObject:nil forKey:BLE_My_Glucose_Ary_Key];
    [[NSUserDefaults standardUserDefaults] setObject:nil forKey:BLE_My_Device_Model_key];
    // The device name (BLE_My_User_Login_Key) must be cleared too - otherwise the SDK disconnect callback triggers refreshDeviceNumber and stale device info remains.
    // Device lifecycle end = binding released = the device name is meaningless; AppDelegate relies on it to decide Home/Login, clearing it returns to the login page on the next launch.
    [[NSUserDefaults standardUserDefaults] setObject:nil forKey:BLE_My_User_Login_Key];
    [[NSUserDefaults standardUserDefaults] synchronize];

    [self.glucoseAry removeAllObjects];

    self.dataSyncText = @"--";
    self.rssiText = @"--";
    self.deviceNumber = nil;

    dispatch_async(dispatch_get_main_queue(), ^{
        [self setGlucoseTitleFrom:nil];   // nil resets trend/value/time

        // status panel: do not read the SDK state, force all 4 rows back to "--" (gray dot, spinner stopped)
        // clearing scenarios (Finish device / device expired) do not depend on SDK state timing, clearing everything directly is the most reliable
        if (self.statusContainer.subviews.count == 0) {
            [self _buildStatusPanel];
        }
        UIColor *gray = [UIColor d_textTertiaryColor];
        for (UIView *item in @[self.connectItem, self.bleItem, self.syncItem, self.signalItem]) {
            [self _updateItem:item value:@"--" dotColor:gray spinner:NO];
        }
        self.deviceNumberLabel.text = @"--";
        [self.baseTableView reloadData];
    });
}

@end
