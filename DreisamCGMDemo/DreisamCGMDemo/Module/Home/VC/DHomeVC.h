//
//  DHomeVC.h
//  DreisamCGMDemo
//
//  Created by List on 2025/12/18.
//

#import <UIKit/UIKit.h>
#import "DBaseVC.h"

NS_ASSUME_NONNULL_BEGIN

// Home page: glucose card + Bluetooth / sync status display.
// All UI controls and state properties are internal implementation details, collected in the class extension in the .m file,
// the outside world only needs [DHomeVC new] to use it.
@interface DHomeVC : DBaseVC <UITableViewDelegate,UITableViewDataSource>

@end

NS_ASSUME_NONNULL_END
