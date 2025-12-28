//
//  MnaResourceResult.h
//  AccFrameCore
//
//  Created by 调包侠 on 2023/8/9.
//  Copyright © 2023 Tencent. All rights reserved.
//

#import <Foundation/Foundation.h>
#import "MnaResource.h"

NS_ASSUME_NONNULL_BEGIN

// 当前的下载结果
@interface MnaResourceResult : NSObject

// 资源是否更新中
@property(nonatomic, assign, getter=isUpdating) BOOL updating;
// 资源出错的原因
@property(nonatomic, strong) NSError *error;
// 更新的资源
@property(nonatomic, strong) MnaResource *resource;

// 监听 下载进度和完成时机
- (void)addObserverWithProgress:(void (^)(NSProgress *downloadProgress))progress complete:(void (^)(MnaResource *resource, NSError *error))complete;

// 更新进度
- (void)progressChanged:(NSProgress *)downloadProgress;
// 任务完成
- (void)finish:(NSError * _Nullable)error;

@end

NS_ASSUME_NONNULL_END
