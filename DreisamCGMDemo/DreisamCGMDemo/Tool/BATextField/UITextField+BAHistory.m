//
//  UITextField+BAHistory.m
//  BAKit
//
//  Created by boai on 2017/6/10.
//  Copyright © 2017年 boai. All rights reserved.
//

#import "UITextField+BAHistory.h"
#import "BAKit_ConfigurationDefine.h"
#import "UIView+BAFrame.h"
#import "BAKit_UserDefaults.h"

static CGFloat const kBAAnimationDuration = 0.2f;

static NSString * const kCellID = @"UITextFieldHistoryCell";
static void *tableView_historyKey = @"tableView_historyKey";

@interface UITextField ()<UITableViewDelegate, UITableViewDataSource, UITextFieldDelegate>

@property(nonatomic, strong) UITableView *tableView_history;

@end

@implementation UITextField (BAHistory)

/// 找一个合适的"下拉表容器"：优先找 self所在控制器的 view，否则找最顶层的 superview。
/// 关键：不能放在 self.superview（输入框的直接父 view）上，因为下拉表会超出其 bounds，
///       造成"能看见但点不动"（UIKit hitTest 拒绝 superview.bounds 外的区域）。
- (UIView *)ba_preferredDropdownContainer
{
    UIResponder *responder = self;
    while (responder) {
        responder = [responder nextResponder];
        if ([responder isKindOfClass:[UIViewController class]]) {
            return ((UIViewController *)responder).view;
        }
    }
    UIView *top = self;
    while (top.superview) top = top.superview;
    return top;
}

/**
 同步输入内容到 NSUserDefaults
 */
- (void)ba_textFieldHistoryArraySynchronize
{
    if (BAKit_stringIsBlank_pod(self.ba_textFieldID) || BAKit_stringIsBlank_pod(self.text))
    {
        return;
    }
    
    NSDictionary *dict = [BAKit_NSUserDefaults objectForKey:kCellID];
    NSArray *historyArray = dict[self.ba_textFieldID];
    NSMutableArray *historyArray_new = [NSMutableArray arrayWithArray:historyArray];
    
    __block BOOL isHaveSameRecord = false;
    BAKit_WeakSelf
    [historyArray_new enumerateObjectsUsingBlock:^(id  _Nonnull obj, NSUInteger idx, BOOL * _Nonnull stop) {
        
        BAKit_StrongSelf
        if ([(NSString *)obj isEqualToString:self.text])
        {
            *stop = true;
            isHaveSameRecord = true;
        }
        
    }];
    
    if (isHaveSameRecord)
    {
        return;
    }
    
    [historyArray_new insertObject:self.text atIndex:0];
    
    NSMutableDictionary *dict2 = [NSMutableDictionary dictionaryWithDictionary:dict];
    [dict2 setObject:historyArray_new forKey:self.ba_textFieldID];
    
    [BAKit_NSUserDefaults setObject:dict2 forKey:kCellID];
}

/**
 显示 HistoryArray
 */
- (void)ba_textFieldHistoryArrayShow
{
    NSArray *history = self.ba_textFieldHistoryArray;
    if (self.tableView_history.superview != nil || history == nil || history.count == 0)
    {
        return;
    }
    
    UIView *host = [self ba_preferredDropdownContainer];
    // 把 "self 相对自己 superview 的 x/bottom/width" 换算成相对 host 的坐标
    CGRect selfFrameInHost = [self.superview convertRect:self.frame toView:host];
    CGFloat originX = CGRectGetMinX(selfFrameInHost);
    CGFloat originY = CGRectGetMaxY(selfFrameInHost) + 1;
    CGFloat width   = CGRectGetWidth(selfFrameInHost);
    
    CGRect frame1 = CGRectMake(originX, originY, width, 1);
    CGRect frame2 = CGRectMake(originX, originY, width,
                               MIN(BAKit_Margin_150_pod * 2,
                                   BAKit_Margin_44_pod * ((history.count>=4)?4:history.count) + BAKit_Margin_30_pod));

    self.tableView_history.frame = frame1;
    [host addSubview:self.tableView_history];

    BAKit_WeakSelf
    [UIView animateWithDuration:kBAAnimationDuration animations:^{
        BAKit_StrongSelf
        self.tableView_history.frame = frame2;
    }];
    [self.tableView_history reloadData];
}

/**
 隐藏 HistoryArray
 */
- (void)ba_textFieldHistoryArrayHide
{
    if (self.tableView_history.superview == nil)
    {
        return;
    }
    
    UIView *host = self.tableView_history.superview;
    CGRect selfFrameInHost = [self.superview convertRect:self.frame toView:host];
    CGFloat originX = CGRectGetMinX(selfFrameInHost);
    CGFloat originY = CGRectGetMaxY(selfFrameInHost) + 1;
    CGFloat width   = CGRectGetWidth(selfFrameInHost);
    CGRect frame1 = CGRectMake(originX, originY, width, 1);
    
    BAKit_WeakSelf
    [UIView animateWithDuration:kBAAnimationDuration animations:^{
        BAKit_StrongSelf
        self.tableView_history.frame = frame1;
    } completion:^(BOOL finished) {
        BAKit_StrongSelf
        [self.tableView_history removeFromSuperview];
    }];
}

/**
 清除 HistoryArray
 */
- (void)ba_textFieldHistoryArrayClear
{
    [BAKit_UserDefaults ba_archive_removeObjectForKey:kCellID];
}

- (void)handleButtonAction:(UIButton *)sender
{
    [self ba_textFieldHistoryArrayClear];
    [self ba_textFieldHistoryArrayHide];
}

#pragma mark - UITableViewDelegate, UITableViewDataSource
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wobjc-protocol-method-implementation"
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView
{
    return 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section
{
    return self.ba_textFieldHistoryArray.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath
{
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:kCellID];
    if (!cell)
    {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:kCellID];
    }
    cell.textLabel.text = self.ba_textFieldHistoryArray[indexPath.row];
    
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath
{
    self.text = self.ba_textFieldHistoryArray[indexPath.row];
    [self ba_textFieldHistoryArrayHide];
}

- (CGFloat)tableView:(UITableView *)tableView heightForFooterInSection:(NSInteger)section
{
    return BAKit_Margin_30_pod;
}

#pragma clang diagnostic pop
#pragma mark tableview delegate
- (UIView *)tableView:(UITableView *)tableView viewForFooterInSection:(NSInteger)section
{
    UIButton *clearButton = [UIButton buttonWithType:UIButtonTypeCustom];
    
    if (BAKit_stringIsBlank_pod(self.ba_clearButtonTitle))
    {
        self.ba_clearButtonTitle = @"Clear";
    }
    if (!self.ba_clearButtonTitleColor)
    {
        self.ba_clearButtonTitleColor = [[UIColor blueColor] colorWithAlphaComponent:0.5f];
    }
    [clearButton setTitle:self.ba_clearButtonTitle forState:UIControlStateNormal];
    [clearButton setTitleColor:self.ba_clearButtonTitleColor forState:UIControlStateNormal];
    [clearButton addTarget:self action:@selector(handleButtonAction:) forControlEvents:UIControlEventTouchUpInside];
    [clearButton setBackgroundColor:tableView.backgroundColor];
    return clearButton;
}

- (BOOL)tableView:(UITableView *)tableView canEditRowAtIndexPath:(NSIndexPath *)indexPath{
    return YES;
}

- (UITableViewCellEditingStyle)tableView:(UITableView *)tableView editingStyleForRowAtIndexPath:(NSIndexPath *)indexPath{
    return UITableViewCellEditingStyleDelete;
}

- (void)tableView:(UITableView *)tableView commitEditingStyle:(UITableViewCellEditingStyle)editingStyle forRowAtIndexPath:(NSIndexPath *)indexPath{
    
    NSDictionary *dict = [BAKit_NSUserDefaults objectForKey:kCellID];
    NSArray *historyArray = dict[self.ba_textFieldID];
    NSMutableArray *historyArray_new = [NSMutableArray arrayWithArray:historyArray];
    [historyArray_new removeObject:self.ba_textFieldHistoryArray[indexPath.row]];
    
    NSMutableDictionary *dict2 = [NSMutableDictionary dictionaryWithDictionary:dict];
    [dict2 setObject:historyArray_new forKey:self.ba_textFieldID];
    
    [BAKit_NSUserDefaults setObject:dict2 forKey:kCellID];
    
    [self ba_textFieldHistoryArrayHide];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [self ba_textFieldHistoryArrayShow];
    });
    
}
#pragma mark - setter / getter

- (void)setBa_textFieldID:(NSString *)ba_textFieldID
{
    BAKit_Objc_setObj(@selector(ba_textFieldID), ba_textFieldID);
}

- (NSString *)ba_textFieldID
{
    return BAKit_Objc_getObj;
}

- (NSArray *)ba_textFieldHistoryArray
{
    if (BAKit_stringIsBlank_pod(self.ba_textFieldID))
    {
        return nil;
    }
    
    NSDictionary *dict = [BAKit_NSUserDefaults objectForKey:kCellID];
    
    if (dict != nil)
    {
        return dict[self.ba_textFieldID];
    }
    return nil;
}

- (void)setBa_clearButtonTitle:(NSString *)ba_clearButtonTitle
{
    BAKit_Objc_setObj(@selector(ba_clearButtonTitle), ba_clearButtonTitle);
}

- (NSString *)ba_clearButtonTitle
{
    return BAKit_Objc_getObj;
}

- (void)setBa_clearButtonTitleColor:(UIColor *)ba_clearButtonTitleColor
{
    BAKit_Objc_setObj(@selector(ba_clearButtonTitleColor), ba_clearButtonTitleColor);
}

- (UIColor *)ba_clearButtonTitleColor
{
    return BAKit_Objc_getObj;
}

- (UITableView *)tableView_history
{
    UITableView *tableView2 = objc_getAssociatedObject(self, tableView_historyKey);

    if (!tableView2)
    {
        tableView2 = [[UITableView alloc] init];
        tableView2.backgroundColor = BAKit_Color_Gray_11_pod;
        tableView2.delegate = self;
        tableView2.dataSource = self;
        
//        tableView2.estimatedRowHeight = BAKit_Margin_40;
//        tableView2.rowHeight = UITableViewAutomaticDimension;
        
        tableView2.layer.borderColor = [UIColor lightGrayColor].CGColor;
        tableView2.layer.borderWidth = 1;
        
        [tableView2 registerClass:[UITableViewCell class] forCellReuseIdentifier:kCellID];
        
        objc_setAssociatedObject(self, tableView_historyKey, tableView2, OBJC_ASSOCIATION_RETAIN);
    }
    return tableView2;
}

@end
