//
//  MnaResourceResult.m
//  AccFrameCore
//
//  Created by 调包侠 on 2023/8/9.
//  Copyright © 2023 Tencent. All rights reserved.
//

#import "MnaResourceResult.h"

@interface MnaResourceResult ()

// 任务完成的回调
//@property(nonatomic, copy) void (^complete)(MnaResource *resource, NSError *error);
//// 任务完成的回调
//@property(nonatomic, copy) void (^progressBlock)(NSProgress *downloadProgress);
// 任务完成的监听者们
@property(nonatomic, strong) NSMutableArray *completeListers;
// 任务进度的监听者们
@property(nonatomic, strong) NSMutableArray *progressListers;
// 任务是否已经下载完成
@property(nonatomic, assign, getter=isFinished) BOOL finished;
@end

// 下载结果
@implementation MnaResourceResult

- (void)addObserverWithProgress:(void (^)(NSProgress * _Nonnull))progress complete:(void (^)(MnaResource * _Nonnull, NSError * _Nonnull))complete {
    // 如果添加监听的时候任务已经完成，就直接回调出去
    if (self.isFinished) {
        if (complete) {
            complete(self.resource, self.error);
        }
        return;
    }
    if (progress) {
        [self.progressListers addObject:progress];
    }
    if (complete) {
        [self.completeListers addObject:complete];
    }
}

- (void)progressChanged:(NSProgress *)downloadProgress {
    for (void (^progressBlock)(NSProgress *) in self.progressListers) {
        progressBlock(downloadProgress);
    }
}

- (void)finish:(NSError * _Nullable)error {
    self.updating = NO;
    self.error = error;
    self.finished = YES;
    for (void (^completeBlock)(MnaResource * _Nonnull, NSError *) in self.completeListers) {
        completeBlock(self.resource, error);
    }
    [self.progressListers removeAllObjects];
    [self.completeListers removeAllObjects];
}

#pragma mark - Getter
- (NSMutableArray *)completeListers {
    if (!_completeListers) {
        _completeListers = [NSMutableArray array];
    }
    return _completeListers;
}

- (NSMutableArray *)progressListers {
    if (!_progressListers) {
        _progressListers = [NSMutableArray array];
    }
    return _progressListers;
}

@end
