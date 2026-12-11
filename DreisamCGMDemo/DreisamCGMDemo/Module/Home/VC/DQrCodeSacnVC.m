//
//  DQrCodeSacnVC.m
//  DreisamCGMDemo
//
//  Created by List on 2025/12/19.
//

#import "DQrCodeSacnVC.h"
#import "QRCScanner.h"
#import "MJExtension.h"
#import "UIColor+DTheme.h"
#import "ListHub.h"

@interface DQrCodeSacnVC ()<QRCodeScanneDelegate,UIImagePickerControllerDelegate,UINavigationControllerDelegate>

@property (nonatomic, strong)  QRCScanner *scanner;
@property (nonatomic, strong) UIView *tipContainer;
@property (nonatomic, strong) UILabel *tipTitle;
@property (nonatomic, strong) UILabel *tipSubtitle;

@end

@implementation DQrCodeSacnVC
 

- (void)viewDidLoad {
    [super viewDidLoad];
    self.navigationItem.title = @"Scan QR Code";
    self.view.backgroundColor = [UIColor d_bgColor];

    [self setupTipOverlay];
}

- (void)setupTipOverlay {
    self.tipContainer = [[UIView alloc] init];
    self.tipContainer.backgroundColor = [[UIColor d_cardBgColor] colorWithAlphaComponent:0.96];
    self.tipContainer.layer.cornerRadius = 16;
    self.tipContainer.layer.shadowColor = [UIColor colorWithWhite:0 alpha:0.12].CGColor;
    self.tipContainer.layer.shadowOpacity = 1;
    self.tipContainer.layer.shadowOffset = CGSizeMake(0, 4);
    self.tipContainer.layer.shadowRadius = 16;
    self.tipContainer.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.tipContainer];

    self.tipTitle = [[UILabel alloc] init];
    self.tipTitle.text = @"Align the QR code";
    self.tipTitle.textColor = [UIColor d_textPrimaryColor];
    self.tipTitle.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    self.tipTitle.textAlignment = NSTextAlignmentCenter;
    self.tipTitle.translatesAutoresizingMaskIntoConstraints = NO;
    [self.tipContainer addSubview:self.tipTitle];

    self.tipSubtitle = [[UILabel alloc] init];
    self.tipSubtitle.text = @"Please scan the device QR code to pair";
    self.tipSubtitle.textColor = [UIColor d_textSecondaryColor];
    self.tipSubtitle.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
    self.tipSubtitle.textAlignment = NSTextAlignmentCenter;
    self.tipSubtitle.numberOfLines = 0;
    self.tipSubtitle.translatesAutoresizingMaskIntoConstraints = NO;
    [self.tipContainer addSubview:self.tipSubtitle];

    CGFloat bottomInset = 36;
    if (@available(iOS 11.0, *)) {
        bottomInset += self.view.safeAreaInsets.bottom;
    }

    [NSLayoutConstraint activateConstraints:@[
        [self.tipContainer.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [self.tipContainer.leadingAnchor constraintGreaterThanOrEqualToAnchor:self.view.leadingAnchor constant:24],
        [self.tipContainer.trailingAnchor constraintLessThanOrEqualToAnchor:self.view.trailingAnchor constant:-24],
        [self.tipContainer.widthAnchor constraintLessThanOrEqualToConstant:340],
        [self.tipContainer.bottomAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.bottomAnchor constant:-24],

        [self.tipTitle.topAnchor constraintEqualToAnchor:self.tipContainer.topAnchor constant:18],
        [self.tipTitle.leadingAnchor constraintEqualToAnchor:self.tipContainer.leadingAnchor constant:24],
        [self.tipTitle.trailingAnchor constraintEqualToAnchor:self.tipContainer.trailingAnchor constant:-24],

        [self.tipSubtitle.topAnchor constraintEqualToAnchor:self.tipTitle.bottomAnchor constant:6],
        [self.tipSubtitle.leadingAnchor constraintEqualToAnchor:self.tipContainer.leadingAnchor constant:24],
        [self.tipSubtitle.trailingAnchor constraintEqualToAnchor:self.tipContainer.trailingAnchor constant:-24],
        [self.tipSubtitle.bottomAnchor constraintEqualToAnchor:self.tipContainer.bottomAnchor constant:-18],
    ]];
}

-(void)viewWillAppear:(BOOL)animated{
    [super viewWillAppear:animated];
    // Keep the scanner layer at the bottom and the tip layer on top
    if (self.scanner && self.scanner.superview != self.view) {
        [self.view insertSubview:self.scanner atIndex:0];
    }
    if (self.tipContainer) {
        [self.view bringSubviewToFront:self.tipContainer];
    }
}
 
-(QRCScanner *)scanner{
    if (!_scanner) {
        _scanner = [[QRCScanner alloc] initQRCScannerWithView:self.view];
        _scanner.delegate = self;
        _scanner.scanningLieColor = [UIColor d_primaryColor];
        _scanner.notSreachScannerBlock =^(UIButton *sender){
        };
    }
    return _scanner;
}


#pragma mark  - QR code scanned successfully
- (void)didFinshedScanningQRCode:(NSString *)result{
    __weak typeof(self)weakSelf = self;
    
    if (self.isAddDevice) {
        
        [ListHub showLoadingText:nil maskBackgroudEdit:NO showForever:YES];
        
        [DreisamLibManage.shareLib.bleManage bindDevice:result processProgress:^(DreisamBindingProcessState state) {
            if (state==DreisamBindingProcessStateScanning) {
                [ListHub showLoadingText:@"Scanning" maskBackgroudEdit:NO showForever:YES];
            }else if (state==DreisamBindingProcessStateConnecting){
                [ListHub showLoadingText:@"Connecting" maskBackgroudEdit:NO showForever:YES];
            }else if (state==DreisamBindingProcessStateInBinding){
                [ListHub showLoadingText:@"InBinding" maskBackgroudEdit:NO showForever:YES];
            }
            
        } successCallback:^(DreisamDeviceModel *deviceModel) {
            [ListHub showText:@"Binding successful" maskBackgroudEdit:YES];
            
            // cache: only store the device model when a valid SN is returned (bindDevice's successCallback
            // is always called; if the server does not return device_sn, storing it would leave an empty SN
            // and the home page badge would be blank or overwrite the valid SN saved at login)
            if (deviceModel.device_sn.length > 0) {
                NSData *jsonData = [[deviceModel mj_keyValues] mj_JSONData];
                [[NSUserDefaults standardUserDefaults] setObject:jsonData forKey:BLE_My_Device_Model_key];
                [[NSUserDefaults standardUserDefaults] synchronize];
            }
            
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                if (weakSelf.codeCompletion) {
                    weakSelf.codeCompletion(result);
                }                
                [weakSelf.navigationController popViewControllerAnimated:YES];
                NSLog(@"resultCallback = %@",deviceModel.device_sn);
            });
            
            
        } errorCallback:^(NSInteger code, NSString *msg) {
            [ListHub showText:@"Binding failure" maskBackgroudEdit:YES];
        }];
    }else{
        if (self.codeCompletion) {
            self.codeCompletion(result);
        }
        [self.navigationController popViewControllerAnimated:YES];
    }
}

/*
#pragma mark - Navigation

// In a storyboard-based application, you will often want to do a little preparation before navigation
- (void)prepareForSegue:(UIStoryboardSegue *)segue sender:(id)sender {
    // Get the new view controller using [segue destinationViewController].
    // Pass the selected object to the new view controller.
}
*/

@end
