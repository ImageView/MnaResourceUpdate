//
//  MnaResourceUpdate.h
//  AccFrameCore
//
//  Created by 调包侠 on 2023/7/31.
//  Copyright © 2023 Tencent. All rights reserved.
//

#import <Foundation/Foundation.h>

#import "MnaResourceResult.h"

NS_ASSUME_NONNULL_BEGIN

// 资源更新模块
@interface MnaResourceUpdate : NSObject

/// 更新资源
/// - Parameters:
///   - resource: 资源信息
///   - complete: error为空表示更新成功
+ (MnaResourceResult *)updateResource:(MnaResource *)resource;

// 暂停某任务
+ (BOOL)suspendResource:(MnaResource *)resource;

// 取消某任务
+ (void)cancelResource:(MnaResource *)resource;

/// 根据url获取资源URL获取资源的下载情况
+ (MnaResourceResult *)obtainReourceWithURL:(NSURL *)downURL;

/// 尝试获取到url对应的下载地址，可能失败（如果设置了自定义下载地址，并且本次启动又没有更新过，会无法获取到）
/// 失败返回nil，有值则对应地址必定有数据
/// - Parameter downloadURL: 下载地址
+ (NSString *)tryGetDestinationPathByURL:(NSURL *)downloadURL;

// 清理过期资源
+ (void)cleanExpiredResource;

@end

NS_ASSUME_NONNULL_END
