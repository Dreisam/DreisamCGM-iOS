//
//  DreisamDeviceModel.h
//  DreisamCGM
//
//  Created by List on 2026/1/14.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface DreisamDeviceModel : NSObject

@property (nonatomic, strong) NSString *estimated_end_at;       /// expire date (Unix seconds)
@property (nonatomic, strong) NSString *device_sn;              /// sn
@property (nonatomic, strong) NSString *product_name;           /// product name
@property (nonatomic, strong) NSString *icon_url;               /// icon
@property (nonatomic, strong) NSString *bound_at;               /// bound time (Unix seconds)
@property (nonatomic, strong) NSString *activated_at;           /// activated time (Unix seconds)
///
@end

NS_ASSUME_NONNULL_END
