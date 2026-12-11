//
//  UIColor+DTheme.m
//  DreisamCGMDemo
//
//  Created by AI on 2026/8/13.
//

#import "UIColor+DTheme.h"

@implementation UIColor (DTheme)

+ (UIColor *)d_primaryColor {
    return [UIColor d_colorWithHex:0xFF7711];
}

+ (UIColor *)d_primaryDarkColor {
    return [UIColor d_colorWithHex:0xCC5F0D];
}

+ (UIColor *)d_primaryLightColor {
    return [UIColor d_colorWithHex:0xFFF0E5];
}

+ (UIColor *)d_bgColor {
    return [UIColor d_colorWithHex:0xF5F7FA];
}

+ (UIColor *)d_cardBgColor {
    return [UIColor whiteColor];
}

+ (UIColor *)d_textPrimaryColor {
    return [UIColor d_colorWithHex:0x1A1A1A];
}

+ (UIColor *)d_textSecondaryColor {
    return [UIColor d_colorWithHex:0x666666];
}

+ (UIColor *)d_textTertiaryColor {
    return [UIColor d_colorWithHex:0x999999];
}

+ (UIColor *)d_dividerColor {
    return [UIColor d_colorWithHex:0xEBEDF0];
}

+ (UIColor *)d_borderColor {
    return [UIColor d_colorWithHex:0xE5E7EB];
}

+ (UIColor *)d_successColor {
    return [UIColor d_colorWithHex:0x34C759];
}

+ (UIColor *)d_warningColor {
    return [UIColor d_colorWithHex:0xFF9F0A];
}

+ (UIColor *)d_errorColor {
    return [UIColor d_colorWithHex:0xFF3B30];
}

+ (UIColor *)d_gradientStartColor {
    return [UIColor d_colorWithHex:0xFF7711];
}

+ (UIColor *)d_gradientEndColor {
    return [UIColor d_colorWithHex:0xFFAA55];
}

+ (UIColor *)d_colorWithHex:(uint32_t)hex {
    return [UIColor d_colorWithHex:hex alpha:1.0];
}

+ (UIColor *)d_colorWithHex:(uint32_t)hex alpha:(CGFloat)alpha {
    CGFloat r = ((hex & 0xFF0000) >> 16) / 255.0f;
    CGFloat g = ((hex & 0x00FF00) >> 8) / 255.0f;
    CGFloat b = (hex & 0x0000FF) / 255.0f;
    return [UIColor colorWithRed:r green:g blue:b alpha:alpha];
}

@end
