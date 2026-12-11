//
//  DBaseVC.m
//  DreisamCGMDemo
//
//  Created by List on 2025/12/18.
//

#import "DBaseVC.h"

@implementation DBaseVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor d_bgColor];
    // 强制关闭液体玻璃 / 毛玻璃相关效果
    if (@available(iOS 13.0, *)) {
        UIUserInterfaceStyle style = UIUserInterfaceStyleLight;
        self.view.overrideUserInterfaceStyle = style;
    }
}

- (CAGradientLayer *)d_addPrimaryGradientBackground {
    CAGradientLayer *gradient = [CAGradientLayer layer];
    gradient.frame = self.view.bounds;
    gradient.colors = @[
        (__bridge id)[UIColor d_gradientStartColor].CGColor,
        (__bridge id)[UIColor d_gradientEndColor].CGColor
    ];
    gradient.startPoint = CGPointMake(0, 0);
    gradient.endPoint = CGPointMake(1, 1);
    [self.view.layer insertSublayer:gradient atIndex:0];
    return gradient;
}

- (void)d_applyCardStyle:(UIView *)view {
    view.backgroundColor = [UIColor d_cardBgColor];
    view.layer.cornerRadius = 16;
    view.layer.masksToBounds = NO;
    view.layer.shadowColor = [UIColor colorWithWhite:0.08 alpha:1].CGColor;
    view.layer.shadowOpacity = 0.12;
    view.layer.shadowOffset = CGSizeMake(0, 4);
    view.layer.shadowRadius = 14;
}

- (CAGradientLayer *)d_applyPrimaryButtonStyle:(UIView *)button cornerRadius:(CGFloat)cornerRadius {
    button.layer.cornerRadius = cornerRadius;
    button.layer.masksToBounds = YES;
    CAGradientLayer *gradient = [CAGradientLayer layer];
    gradient.frame = button.bounds;
    gradient.colors = @[
        (__bridge id)[UIColor d_gradientStartColor].CGColor,
        (__bridge id)[UIColor d_gradientEndColor].CGColor
    ];
    gradient.startPoint = CGPointMake(0, 0.5);
    gradient.endPoint = CGPointMake(1, 0.5);
    gradient.cornerRadius = cornerRadius;
    [button.layer insertSublayer:gradient atIndex:0];
    return gradient;
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    for (CALayer *layer in self.view.layer.sublayers) {
        if ([layer isKindOfClass:[CAGradientLayer class]] && layer.frame.size.width > 0 && layer == self.view.layer.sublayers.firstObject) {
            layer.frame = self.view.bounds;
        }
    }
}

@end
