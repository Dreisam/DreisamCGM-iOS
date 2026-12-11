//
//  DLoginVC.h
//  DreisamCGMDemo
//
//  Created by List on 2025/12/25.
//

#import <UIKit/UIKit.h>
#import "DBaseVC.h"

NS_ASSUME_NONNULL_BEGIN

@interface DLoginVC : DBaseVC

@property (nonatomic, strong) CAGradientLayer *bgGradient;
@property (nonatomic, strong) UIView *cardView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;
@property (nonatomic, strong) UITextField *deviceNameFiled;
@property (nonatomic, strong) UIButton *connectBtn;
@property (nonatomic, strong) UIView *inputWrapper;
@property (nonatomic, strong) CAGradientLayer *btnGradient;

@end

NS_ASSUME_NONNULL_END
