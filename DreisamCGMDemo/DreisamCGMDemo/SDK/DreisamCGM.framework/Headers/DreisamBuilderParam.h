//
//  DreisamBuilderParam.h
//  DreisamCGM
//
//  Created by List on 2026/1/9.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface DreisamBuilderParam : NSObject

/// Region，Required
@property (nonatomic, strong) NSString *region;

/// License，Required
@property (nonatomic, strong) NSString *license;

/// Hide log，Default no
@property (nonatomic, assign) BOOL hideLog;

/// Extra Parameters
@property (nonatomic, strong) NSDictionary *extraParameters;

@end

NS_ASSUME_NONNULL_END
