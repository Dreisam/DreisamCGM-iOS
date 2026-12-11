//
//  DNavVC.m
//  DreisamCGMDemo
//
//  Created by List on 2025/12/18.
//

#import "DNavVC.h"

@interface DNavVC ()<UINavigationBarDelegate, UINavigationControllerDelegate>

@end

@implementation DNavVC

+ (void)load {
    [super load];
    // 全局导航栏外观
    if (@available(iOS 13.0, *)) {
        UINavigationBarAppearance *appearance = [[UINavigationBarAppearance alloc] init];
        appearance.backgroundColor = [UIColor d_cardBgColor];
        appearance.titleTextAttributes = @{
            NSForegroundColorAttributeName: [UIColor d_textPrimaryColor],
            NSFontAttributeName: [UIFont systemFontOfSize:18 weight:UIFontWeightSemibold]
        };
        appearance.largeTitleTextAttributes = @{
            NSForegroundColorAttributeName: [UIColor d_textPrimaryColor],
            NSFontAttributeName: [UIFont systemFontOfSize:28 weight:UIFontWeightBold]
        };
        appearance.shadowColor = [UIColor d_dividerColor];
        appearance.shadowImage = nil;
        appearance.backButtonAppearance.normal.titleTextAttributes = @{NSForegroundColorAttributeName: [UIColor d_primaryColor]};
        appearance.backButtonAppearance.highlighted.titleTextAttributes = @{NSForegroundColorAttributeName: [UIColor d_primaryColor]};

        [UINavigationBar appearance].standardAppearance = appearance;
        [UINavigationBar appearance].scrollEdgeAppearance = appearance;
        [UINavigationBar appearance].compactAppearance = appearance;

        // TabBar 外观
        UITabBarAppearance *tabBarAppearance = [[UITabBarAppearance alloc] init];
        tabBarAppearance.backgroundColor = [UIColor d_cardBgColor];
        tabBarAppearance.shadowColor = [UIColor d_dividerColor];
        [UITabBar appearance].standardAppearance = tabBarAppearance;
        if (@available(iOS 15.0, *)) {
            [UITabBar appearance].scrollEdgeAppearance = tabBarAppearance;
        }

        // ToolBar 外观
        UIToolbarAppearance *toolbarAppearance = [[UIToolbarAppearance alloc] init];
        toolbarAppearance.backgroundColor = [UIColor d_cardBgColor];
        toolbarAppearance.shadowColor = [UIColor d_dividerColor];
        [UIToolbar appearance].standardAppearance = toolbarAppearance;
        if (@available(iOS 15.0, *)) {
            [UIToolbar appearance].scrollEdgeAppearance = toolbarAppearance;
        }

        // SearchBar 外观
        [UISearchBar appearance].barTintColor = [UIColor d_cardBgColor];
        [UISearchBar appearance].tintColor = [UIColor d_primaryColor];
        if (@available(iOS 13.0, *)) {
            [UISearchBar appearance].searchTextField.backgroundColor = [UIColor d_bgColor];
            [UISearchBar appearance].searchTextField.textColor = [UIColor d_textPrimaryColor];
        }
    } else {
        [UINavigationBar appearance].barTintColor = [UIColor d_cardBgColor];
        [UINavigationBar appearance].titleTextAttributes = @{
            NSForegroundColorAttributeName: [UIColor d_textPrimaryColor],
            NSFontAttributeName: [UIFont systemFontOfSize:18 weight:UIFontWeightSemibold]
        };
        [UINavigationBar appearance].shadowImage = [UIImage new];
        [UINavigationBar appearance].translucent = NO;
    }
    [UINavigationBar appearance].tintColor = [UIColor d_primaryColor];
    [UINavigationBar appearance].translucent = NO;

    // BarButtonItem 文字颜色
    [UIBarButtonItem appearance].tintColor = [UIColor d_primaryColor];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.delegate = self;
    self.navigationBar.tintColor = [UIColor d_primaryColor];
    self.view.backgroundColor = [UIColor d_bgColor];
    self.interactivePopGestureRecognizer.enabled = YES;
    self.interactivePopGestureRecognizer.delegate = (id<UIGestureRecognizerDelegate>)self;
}

- (UIImage *)imageWithColor:(UIColor *)color {
    CGRect rect = CGRectMake(0.0f, 0.0f, 1.0f, 1.0f);
    UIGraphicsBeginImageContextWithOptions(rect.size, NO, [UIScreen mainScreen].scale);
    CGContextRef context = UIGraphicsGetCurrentContext();
    CGContextSetFillColorWithColor(context, color.CGColor);
    CGContextFillRect(context, rect);
    UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return image;
}

- (void)pushViewController:(UIViewController *)viewController animated:(BOOL)animated {
    if (self.childViewControllers.count > 0) {
        viewController.hidesBottomBarWhenPushed = YES;
        // 使用系统返回按钮，仅在返回按钮外观里控制颜色（已在 +load 里通过 appearance 设置）
        UIBarButtonItem *back = [[UIBarButtonItem alloc] initWithTitle:@"" style:UIBarButtonItemStylePlain target:nil action:nil];
        back.tintColor = [UIColor d_primaryColor];
        viewController.navigationItem.backBarButtonItem = back;
    }
    [super pushViewController:viewController animated:animated];
}

@end
