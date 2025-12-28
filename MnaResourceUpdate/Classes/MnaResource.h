//
//  MnaResource.h
//  AccFrameCore
//
//  Created by 调包侠 on 2023/8/9.
//  Copyright © 2023 Tencent. All rights reserved.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

// 某个资源
@interface MnaResource : NSObject

/// 指定初始化方式
- (instancetype)initWithDownloadURL:(NSURL *)downloadURL NS_DESIGNATED_INITIALIZER;

/// url中支持以;拼接资源的md5
- (instancetype)initWithUrl:(NSString *)url;
#pragma mark - 必填项
/// 下载地址
@property(nonatomic, strong) NSURL *downloadURL;

#pragma mark - 扩展项，非必填
/// 资源下载的目的地址
/// 不赋值的话将根据downloadURL生成默认地址
@property(nonatomic, copy) NSString *destinationPath;

/// 资源md5
/// 可为空，不为空时将在下载前和旧数据的md5比对，比对一样则无需下载。下载成功后也将和下载下来的data比对，比对不一样返回失败
/// 为空时，直接下载，下载后直接存储
@property(nonatomic, copy) NSString *md5Str;

/// 资源的备份地址，如果下载失败，会把备份地址里的数据拷贝到destinationPath
/// 可为空
@property(nonatomic, copy) NSString *backupPath;

/// 资源下载的超时时间，默认为20秒
@property(nonatomic, assign) NSTimeInterval timeOut;

/// 资源为压缩包时，是否需要解压，默认NO
@property(nonatomic, assign) BOOL needUnzip;

/// 资源下载后保留时间(单位：天），超过后自动删除，默认30天，-1永久保留
@property(nonatomic, assign) NSInteger keepDays;

// 资源是否下载完成
- (BOOL)resourceAvailable;

/// 资源是否要解压
- (BOOL)shouldUnzip;


@end

NS_ASSUME_NONNULL_END
