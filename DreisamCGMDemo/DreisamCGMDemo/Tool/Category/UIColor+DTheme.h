//
//  UIColor+DTheme.h
//  DreisamCGMDemo
//
//  Created by AI on 2026/8/13.
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface UIColor (DTheme)

/// 主色 #036EB8
+ (UIColor *)d_primaryColor;
/// 主色深色 #025492
+ (UIColor *)d_primaryDarkColor;
/// 主色浅色 #E8F2FB
+ (UIColor *)d_primaryLightColor;

/// 页面背景 #F5F7FA
+ (UIColor *)d_bgColor;
/// 卡片背景 #FFFFFF
+ (UIColor *)d_cardBgColor;
/// 主文字 #1A1A1A
+ (UIColor *)d_textPrimaryColor;
/// 次文字 #666666
+ (UIColor *)d_textSecondaryColor;
/// 辅助文字 #999999
+ (UIColor *)d_textTertiaryColor;
/// 分割线 #EBEDF0
+ (UIColor *)d_dividerColor;
/// 边框 #E5E7EB
+ (UIColor *)d_borderColor;

/// 成功 #34C759
+ (UIColor *)d_successColor;
/// 警告 #FF9F0A
+ (UIColor *)d_warningColor;
/// 错误 #FF3B30
+ (UIColor *)d_errorColor;

/// 主色渐变起始 #036EB8
+ (UIColor *)d_gradientStartColor;
/// 主色渐变结束 #00A3E0
+ (UIColor *)d_gradientEndColor;

/// Hex 颜色
+ (UIColor *)d_colorWithHex:(uint32_t)hex;
+ (UIColor *)d_colorWithHex:(uint32_t)hex alpha:(CGFloat)alpha;

@end

NS_ASSUME_NONNULL_END
