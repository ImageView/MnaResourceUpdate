//
//  MnaResource.m
//  AccFrameCore
//
//  Created by 调包侠 on 2023/8/9.
//  Copyright © 2023 Tencent. All rights reserved.
//

#import "MnaResource.h"
#import "NSString+MnaResource.h"

@interface MnaResource ()

@end

// 资源
@implementation MnaResource

- (instancetype)init {
    [NSException raise:@"禁止使用init方法" format:@"请使用initWithDownloadURL"];
    return nil;
}

- (instancetype)initWithUrl:(NSString *)url {
    NSURL *downloadURL;
    NSString *resourceMD5 = nil;
    if ([url containsString:@";"]) {
        NSArray *list = [url componentsSeparatedByString:@";"];
        downloadURL = [NSURL URLWithString:list.firstObject];
        if (list.count > 1) {
            resourceMD5 = list[1];
        }
    } else {
        downloadURL = [NSURL URLWithString:url];
    }
    self = [self initWithDownloadURL:downloadURL];
    self.md5Str = resourceMD5;
    return self;
}

- (instancetype)initWithDownloadURL:(NSURL *)downloadURL
{
    self = [super init];
    if (self) {
        self.timeOut = 20;
        self.downloadURL = downloadURL;
        self.keepDays = 30;
    }
    return self;
}

- (BOOL)resourceAvailable {
    return [[NSFileManager defaultManager] fileExistsAtPath:self.destinationPath];
}

- (BOOL)shouldUnzip {
    return self.needUnzip && [self.downloadURL.absoluteString hasSuffix:@".zip"];
}

- (NSString *)destinationPath {
    if (!_destinationPath) {
        _destinationPath = [self createDestinationPath];
    }
    return _destinationPath;
}

// 默认的下载地址 
- (NSString *)createDestinationPath {
    NSString *direcPath = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject stringByAppendingPathComponent:@"MnaResourceUpdate"];
    if (![NSFileManager.defaultManager fileExistsAtPath:direcPath]) {
        [NSFileManager.defaultManager createDirectoryAtPath:direcPath withIntermediateDirectories:YES attributes:nil error:nil];
    }
    NSString *urlMd5 = self.downloadURL.absoluteString.md5String;
    NSString *filePath = [NSString stringWithFormat:@"%@/%@",direcPath, urlMd5];
    if (![self shouldUnzip] && self.downloadURL.pathExtension.length > 0) {
        filePath = [filePath stringByAppendingFormat:@".%@", self.downloadURL.pathExtension];
    }
    return filePath;
}
@end
