//
//  NSDateFormatter+XTDateFormatter.m
//  XiaoTian
//
//  Created by 李伟健 on 2024/1/10.
//

#import "NSDateFormatter+XTDateFormatter.h"

@implementation NSDateFormatter (XTDateFormatter)
+(NSDateFormatter *)xtDateFormatterWithFormat:(NSString *)format{
    NSDateFormatter *dateFormatter = [[NSDateFormatter alloc] init];
    [dateFormatter setTimeZone:[NSTimeZone systemTimeZone]];
    [dateFormatter setDateFormat:format];
    dateFormatter.locale = [NSLocale currentLocale];
    dateFormatter.calendar = [NSCalendar currentCalendar];
    return dateFormatter;
}
+(NSDateFormatter *)cn_xtDateFormatterWithFormat:(NSString *)format{
    NSDateFormatter *dateFormatter = [[NSDateFormatter alloc] init];
    [dateFormatter setTimeZone:[NSTimeZone systemTimeZone]];
    [dateFormatter setDateFormat:format];
    dateFormatter.locale = [NSLocale currentLocale];
    dateFormatter.calendar = [NSCalendar currentCalendar];
    return dateFormatter;
}
@end
