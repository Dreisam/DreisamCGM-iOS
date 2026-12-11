//
//  DLoginVC.m
//  DreisamCGMDemo
//
//  Created by List on 2025/12/25.
//

#import "DLoginVC.h"
#import "DQrCodeSacnVC.h"
#import "DHomeVC.h"
#import "DNavVC.h"
#import "AppDelegate.h"
#import "BATextField.h"

@implementation DLoginVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.navigationController.navigationBarHidden = YES;
    self.bgGradient = [self d_addPrimaryGradientBackground];

    [self setupTopHeader];
    [self setupCardAndControls];

    // data logic
    self.deviceNameFiled.ba_textFieldID = @"user_account";
    self.deviceNameFiled.placeholder = @"Token";
    [self.connectBtn setTitle:@"Login" forState:UIControlStateNormal];
    self.titleLabel.text = @"DreisamCGM";
    self.subtitleLabel.text = @"Sign in to continue";
    self.deviceNameFiled.text = [[NSUserDefaults standardUserDefaults] objectForKey:@"deviceNameFiled"];
    [self.deviceNameFiled addTarget:self action:@selector(textFieldChange:) forControlEvents:UIControlEventEditingChanged];
    [self.deviceNameFiled addTarget:self action:@selector(textFieldChange:) forControlEvents:UIControlEventEditingDidBegin];

    [[NSUserDefaults standardUserDefaults] setObject:nil forKey:BLE_My_User_Login_Key];
    [[NSUserDefaults standardUserDefaults] setObject:nil forKey:BLE_My_Glucose_Ary_Key];
    [[NSUserDefaults standardUserDefaults] synchronize];
    
}

- (void)setupTopHeader {
    self.titleLabel = [[UILabel alloc] init];
    self.titleLabel.textColor = UIColor.whiteColor;
    self.titleLabel.font = [UIFont systemFontOfSize:32 weight:UIFontWeightBold];
    self.titleLabel.textAlignment = NSTextAlignmentCenter;
    self.titleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.titleLabel];

    self.subtitleLabel = [[UILabel alloc] init];
    self.subtitleLabel.textColor = [UIColor colorWithWhite:1 alpha:0.85];
    self.subtitleLabel.font = [UIFont systemFontOfSize:16];
    self.subtitleLabel.textAlignment = NSTextAlignmentCenter;
    self.subtitleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.subtitleLabel];

    [NSLayoutConstraint activateConstraints:@[
        [self.titleLabel.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:60],
        [self.titleLabel.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:24],
        [self.titleLabel.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-24],
        [self.subtitleLabel.topAnchor constraintEqualToAnchor:self.titleLabel.bottomAnchor constant:10],
        [self.subtitleLabel.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:24],
        [self.subtitleLabel.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-24],
    ]];
}

- (void)setupCardAndControls {
    self.cardView = [[UIView alloc] init];
    self.cardView.backgroundColor = [UIColor d_cardBgColor];
    self.cardView.layer.cornerRadius = 24;
    self.cardView.layer.shadowColor = [UIColor colorWithWhite:0 alpha:0.18].CGColor;
    self.cardView.layer.shadowOpacity = 1;
    self.cardView.layer.shadowOffset = CGSizeMake(0, 10);
    self.cardView.layer.shadowRadius = 28;
    self.cardView.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.cardView];

    // scan button
    UIButton *scanBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    [scanBtn setTitle:@"Scan QR" forState:UIControlStateNormal];
    if (@available(iOS 13.0, *)) {
        [scanBtn setImage:[UIImage systemImageNamed:@"qrcode.viewfinder"] forState:UIControlStateNormal];
    }
    scanBtn.tintColor = [UIColor d_primaryColor];
    scanBtn.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    scanBtn.backgroundColor = [UIColor d_primaryLightColor];
    scanBtn.layer.cornerRadius = 14;
    scanBtn.layer.masksToBounds = YES;
    scanBtn.semanticContentAttribute = UISemanticContentAttributeForceLeftToRight;
    scanBtn.imageEdgeInsets = UIEdgeInsetsMake(0, -4, 0, 4);
    scanBtn.titleEdgeInsets = UIEdgeInsetsMake(0, 4, 0, -4);
    [scanBtn addTarget:self action:@selector(scanBtnAction:) forControlEvents:UIControlEventTouchUpInside];
    scanBtn.translatesAutoresizingMaskIntoConstraints = NO;
    [self.cardView addSubview:scanBtn];

    // input container (the hierarchy no longer matters here, BAHistory automatically puts the dropdown on the controller self.view)
    self.inputWrapper = [[UIView alloc] init];
    self.inputWrapper.backgroundColor = [UIColor d_bgColor];
    self.inputWrapper.layer.cornerRadius = 14;
    self.inputWrapper.layer.borderWidth = 1.5;
    self.inputWrapper.layer.borderColor = [UIColor d_borderColor].CGColor;
    self.inputWrapper.translatesAutoresizingMaskIntoConstraints = NO;
    [self.cardView addSubview:self.inputWrapper];

    UIImageView *prefixIcon = [[UIImageView alloc] init];
    prefixIcon.tintColor = [UIColor d_primaryColor];
    prefixIcon.contentMode = UIViewContentModeScaleAspectFit;
    if (@available(iOS 13.0, *)) {
        prefixIcon.image = [UIImage systemImageNamed:@"person.text.rectangle"];
    }
    prefixIcon.translatesAutoresizingMaskIntoConstraints = NO;
    [self.inputWrapper addSubview:prefixIcon];

    self.deviceNameFiled = [[UITextField alloc] init];
    self.deviceNameFiled.borderStyle = UITextBorderStyleNone;
    self.deviceNameFiled.backgroundColor = UIColor.clearColor;
    self.deviceNameFiled.font = [UIFont systemFontOfSize:16 weight:UIFontWeightMedium];
    self.deviceNameFiled.textColor = [UIColor d_textPrimaryColor];
    self.deviceNameFiled.tintColor = [UIColor d_primaryColor];
    self.deviceNameFiled.translatesAutoresizingMaskIntoConstraints = NO;
    [self.inputWrapper addSubview:self.deviceNameFiled];

    self.connectBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    [self.connectBtn setTitle:@"Connect" forState:UIControlStateNormal];
    self.connectBtn.layer.cornerRadius = 16;
    self.connectBtn.layer.masksToBounds = YES;
    [self.connectBtn setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    [self.connectBtn setTitleColor:[UIColor colorWithWhite:1 alpha:0.7] forState:UIControlStateHighlighted];
    [self.connectBtn setTitleColor:[UIColor colorWithWhite:1 alpha:0.5] forState:UIControlStateDisabled];
    self.connectBtn.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    [self.connectBtn addTarget:self action:@selector(connectBtnAction:) forControlEvents:UIControlEventTouchUpInside];
    self.connectBtn.translatesAutoresizingMaskIntoConstraints = NO;
    [self.cardView addSubview:self.connectBtn];

    [NSLayoutConstraint activateConstraints:@[
        [self.cardView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:20],
        [self.cardView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-20],
        [self.cardView.topAnchor constraintEqualToAnchor:self.subtitleLabel.bottomAnchor constant:28],

        [scanBtn.topAnchor constraintEqualToAnchor:self.cardView.topAnchor constant:24],
        [scanBtn.heightAnchor constraintEqualToConstant:44],
        [scanBtn.leadingAnchor constraintEqualToAnchor:self.cardView.leadingAnchor constant:24],
        [scanBtn.trailingAnchor constraintEqualToAnchor:self.cardView.trailingAnchor constant:-24],

        [self.inputWrapper.topAnchor constraintEqualToAnchor:scanBtn.bottomAnchor constant:16],
        [self.inputWrapper.leadingAnchor constraintEqualToAnchor:self.cardView.leadingAnchor constant:24],
        [self.inputWrapper.trailingAnchor constraintEqualToAnchor:self.cardView.trailingAnchor constant:-24],
        [self.inputWrapper.heightAnchor constraintEqualToConstant:56],

        [prefixIcon.leadingAnchor constraintEqualToAnchor:self.inputWrapper.leadingAnchor constant:16],
        [prefixIcon.centerYAnchor constraintEqualToAnchor:self.inputWrapper.centerYAnchor],
        [prefixIcon.widthAnchor constraintEqualToConstant:22],
        [prefixIcon.heightAnchor constraintEqualToConstant:22],

        [self.deviceNameFiled.leadingAnchor constraintEqualToAnchor:prefixIcon.trailingAnchor constant:10],
        [self.deviceNameFiled.trailingAnchor constraintEqualToAnchor:self.inputWrapper.trailingAnchor constant:-12],
        [self.deviceNameFiled.topAnchor constraintEqualToAnchor:self.inputWrapper.topAnchor constant:8],
        [self.deviceNameFiled.bottomAnchor constraintEqualToAnchor:self.inputWrapper.bottomAnchor constant:-8],

        [self.connectBtn.topAnchor constraintEqualToAnchor:self.inputWrapper.bottomAnchor constant:24],
        [self.connectBtn.leadingAnchor constraintEqualToAnchor:self.cardView.leadingAnchor constant:24],
        [self.connectBtn.trailingAnchor constraintEqualToAnchor:self.cardView.trailingAnchor constant:-24],
        [self.connectBtn.heightAnchor constraintEqualToConstant:54],
        [self.connectBtn.bottomAnchor constraintEqualToAnchor:self.cardView.bottomAnchor constant:-24],
    ]];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.cardView.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:self.cardView.bounds cornerRadius:24].CGPath;
    if (self.connectBtn.bounds.size.width > 0) {
        if (self.btnGradient == nil) {
            self.btnGradient = [CAGradientLayer layer];
            self.btnGradient.colors = @[(__bridge id)[UIColor d_gradientStartColor].CGColor,
                                        (__bridge id)[UIColor d_gradientEndColor].CGColor];
            self.btnGradient.startPoint = CGPointMake(0, 0.5);
            self.btnGradient.endPoint = CGPointMake(1, 0.5);
            self.btnGradient.cornerRadius = 16;
            [self.connectBtn.layer insertSublayer:self.btnGradient atIndex:0];
        }
        self.btnGradient.frame = self.connectBtn.bounds;
    }
}

- (void)scanBtnAction:(id)sender {
    __weak typeof(self)weakSelf = self;
    DQrCodeSacnVC *vc = [DQrCodeSacnVC new];
    vc.codeCompletion = ^(NSString * _Nonnull code) {
        weakSelf.deviceNameFiled.text = code;
    };
    [self.navigationController pushViewController:vc animated:YES];
}

- (void)connectBtnAction:(id)sender {
    if (self.deviceNameFiled.text.length == 0) {
        [ListHub showText:self.deviceNameFiled.placeholder maskBackgroudEdit:YES];
        return;
    }
    [self.deviceNameFiled ba_textFieldHistoryArraySynchronize];
    [self.deviceNameFiled ba_textFieldHistoryArrayHide];
    [[NSUserDefaults standardUserDefaults] setObject:self.deviceNameFiled.text forKey:@"deviceNameFiled"];

    DHomeVC *vc = [DHomeVC new];
    AppDelegate *app = (AppDelegate *)[UIApplication sharedApplication].delegate;
    app.window.rootViewController = [[DNavVC alloc] initWithRootViewController:vc];

    [[NSUserDefaults standardUserDefaults] setObject:self.deviceNameFiled.text forKey:BLE_My_User_Login_Key];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

- (void)textFieldChange:(UITextField *)textField {
    // Fix inside BAHistory: the dropdown is added to the controller self.view (not inputWrapper),
    // the coordinate system has already been converted, so it can be used directly.
    [textField ba_textFieldHistoryArrayShow];
    self.connectBtn.enabled = YES;
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [self.view endEditing:YES];
    self.connectBtn.enabled = YES;
    [self.deviceNameFiled ba_textFieldHistoryArrayHide];
}

- (UIStatusBarStyle)preferredStatusBarStyle { return UIStatusBarStyleLightContent; }

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.navigationController setNavigationBarHidden:YES animated:animated];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self.navigationController setNavigationBarHidden:NO animated:animated];
}

@end
