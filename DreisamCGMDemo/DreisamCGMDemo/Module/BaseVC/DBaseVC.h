//
//  DBaseVC.h
//  DreisamCGMDemo
//
//  Created by List on 2025/12/18.
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface DBaseVC : UIViewController

/// 给 view 添加主色线性渐变背景（#036EB8 → #00A3E0），从左上到右下
- (CAGradientLayer *)d_addPrimaryGradientBackground;
/// 给指定 view 创建圆角阴影卡片样式（圆角16、柔和阴影、白色背景）
- (void)d_applyCardStyle:(UIView *)view;
/// 给指定 view 创建主色渐变背景的按钮
- (CAGradientLayer *)d_applyPrimaryButtonStyle:(UIView *)button cornerRadius:(CGFloat)cornerRadius;

@end

NS_ASSUME_NONNULL_END
