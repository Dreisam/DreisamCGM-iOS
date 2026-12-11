//
//  DreisamLibManage.h
//  DreisamCGM
//
//  Created by List on 2026/1/9.
//

#import <Foundation/Foundation.h>
#include <DreisamCGM/BleManage.h>
#include <DreisamCGM/DreisamBuilderParam.h>
#include <DreisamCGM/DreisamDeviceModel.h>

NS_ASSUME_NONNULL_BEGIN

@interface DreisamLibManage : NSObject

@property (nonatomic, strong, readonly) DreisamBuilderParam *builderParm;

/*
 * DeviceManage module
 */
@property (nonatomic, strong) id<BleManage>bleManage;


/*
 * initialization
 */
+ (instancetype)shareLib;


/// initialization
- (void)initSDKBuilderParam:(DreisamBuilderParam *)builderParam;


/// login
- (void)loginAccessToken:(NSString *)token callback:(void(^)(DreisamEnumState state, DreisamDeviceModel *deviceModel))callback;


/// logout
- (void)logout;


///SDK version
- (NSString *)libVersion;

///SDK log
- (void)connectLogMsgCallback:(void(^)(NSString *logMsg))callback;

@end

NS_ASSUME_NONNULL_END
