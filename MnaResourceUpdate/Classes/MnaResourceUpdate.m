//
//  MnaResourceUpdate.m
//  AccFrameCore
//
//  Created by 调包侠 on 2023/7/31.
//  Copyright © 2023 Tencent. All rights reserved.
//

#import "MnaResourceUpdate.h"
#import "NSData+MnaResource.h"
#import "NSString+MnaResource.h"
#import <SSZipArchive/SSZipArchive.h>
#import <AFNetworking/AFHTTPSessionManager.h>

@interface MnaResourceUpdate ()
// 存储资源的下载情况
@property(nonatomic, strong) NSMutableDictionary *resourceResultStorage;
// session管理器
@property (nonatomic, strong) AFHTTPSessionManager *sessionManager;
// 存储下载的任务task
@property(nonatomic, strong) NSMutableDictionary *taskStorage;

@end

// 资源更新模块
@implementation MnaResourceUpdate

// 用来存储多任务，不对外
+ (instancetype)sharedInstance {
    static dispatch_once_t onceToken;
    static MnaResourceUpdate *instance = nil;
    dispatch_once(&onceToken, ^{
        instance = [[super allocWithZone:NULL] init];
    });
    return instance;
}

+ (id)allocWithZone:(struct _NSZone *)zone {
    return [self sharedInstance];
}

- (instancetype)init
{
    self = [super init];
    if (self) {
        _sessionManager = [[AFHTTPSessionManager alloc] initWithSessionConfiguration:[NSURLSessionConfiguration defaultSessionConfiguration]];
        _sessionManager.responseSerializer = [AFHTTPResponseSerializer serializer];
        _resourceResultStorage = [NSMutableDictionary dictionary];
        _taskStorage = [NSMutableDictionary dictionary];

        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(willTerminate) name:UIApplicationWillTerminateNotification object:nil];
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(notificationBackground:) name:UIApplicationDidEnterBackgroundNotification object:nil];
    }
    return self;
}

- (void)willTerminate {
//    dispatch_sync(dispatch_queue_create("com.resourceUpdate", DISPATCH_QUEUE_SERIAL), ^{
        for (NSURL *downloadURL in self.taskStorage) {
            NSURLSessionDownloadTask *task = self.taskStorage[downloadURL];
            [task cancelByProducingResumeData:^(NSData * _Nullable resumeData) {
                [MnaResourceUpdate saveResumeData:resumeData forDownloadURL:downloadURL];
            }];
        }
//    });
}

- (void)notificationBackground:(id)sender {
    [MnaResourceUpdate clearResourceResult];
}

#pragma mark - Public Method
+ (MnaResourceResult *)updateResource:(MnaResource *)resource {
    MnaResourceResult *result = [self resourceResultForURL:resource.downloadURL];
    if (result) {
        return result;
    }
    result = [[MnaResourceResult alloc] init];
    result.resource = resource;
    
    if (!resource.downloadURL) {
        [self useBackupData:resource];
        [result finish:[NSError errorWithDomain:@"MnaResourceUpdate" code:-1 userInfo:@{NSLocalizedDescriptionKey : @"下载地址为空"}]];
        return result;
    }
    [self storeResourceResult:result forURL:resource.downloadURL];

    if (resource.md5Str) {
        // 旧资源地址
        NSString *downloadPath = nil;
        if ([resource needUnzip]) {
            NSString *urlMd5 = resource.downloadURL.absoluteString.md5String;
            downloadPath = [[self downloadDirectory] stringByAppendingFormat:@"/%@.%@",urlMd5, resource.downloadURL.pathExtension];
        } else {
            downloadPath = resource.destinationPath;
        }
        
        NSData *oldData = [[NSData alloc] initWithContentsOfURL:[NSURL fileURLWithPath:downloadPath]];

#if DEBUG
//        oldData = nil;
#endif
        if (oldData && [resource.md5Str isEqualToString:oldData.md5String]) {
            // md5比对结果相同，无需下载新数据
            [result finish:nil];
            return result;
        }
    }
    result.updating = YES;
    
    NSURLSessionDownloadTask *task = [MnaResourceUpdate sharedInstance].taskStorage[resource.downloadURL];
    if (!task) {
        void (^downloadProgress)(NSProgress *downloadProgress) = ^(NSProgress *downloadProgress) {
            [result progressChanged:downloadProgress];
             NSLog(@"下载进度%f", downloadProgress.fractionCompleted);
        };
        NSURL * (^downloadDestination)(NSURL *targetPath, NSURLResponse *response) = ^NSURL *(NSURL *targetPath, NSURLResponse *response) {
            // 下载目标路径
            NSString *urlMd5 = resource.downloadURL.absoluteString.md5String;
            NSString *downloadPath = [[self downloadDirectory] stringByAppendingFormat:@"/%@.%@",urlMd5, resource.downloadURL.pathExtension];
            NSURL *url = [NSURL fileURLWithPath:downloadPath];
            return url;
        };
        void (^downloadCompletionHandler)(NSURLResponse *response, NSURL *filePath, NSError *error) = ^void(NSURLResponse *response, NSURL *filePath, NSError *error) {
            // 下载完成后清理断点续传的数据
            [[MnaResourceUpdate sharedInstance].taskStorage removeObjectForKey:resource.downloadURL];
            if (error) {
                [self useBackupData:resource];
                [result finish:error];
                return;
            }
            [MnaResourceUpdate saveResumeData:nil forDownloadURL:resource.downloadURL];

            if ([NSFileManager.defaultManager fileExistsAtPath:resource.destinationPath]) {
                [NSFileManager.defaultManager removeItemAtPath:resource.destinationPath error:nil];
            }
            BOOL passCheck = YES;
            if (resource.md5Str) {
                NSData *data = [[NSData alloc] initWithContentsOfURL:filePath];
                NSString *dataMd5String = data ? data.md5String : @"";
                passCheck = [dataMd5String isEqualToString:resource.md5Str];
            }
            if (!passCheck) {
                [self useBackupData:resource];
                [result finish:[NSError errorWithDomain:@"MnaResourceUpdate" code:-3 userInfo:@{NSLocalizedDescriptionKey : @"数据校验不通过"}]];
                return;
            }
            if ([resource shouldUnzip]) {
                // 需要解压
                bool succ = [SSZipArchive unzipFileAtPath:filePath.path toDestination:resource.destinationPath];
                if (succ) {
                    [result finish:nil];
                    [MnaResourceUpdate recordDownloadWithURL:resource.downloadURL.absoluteString filePath:resource.destinationPath expirationDelay:(resource.keepDays * 60 * 60 * 24)];
                } else {
                    [result finish:[NSError errorWithDomain:@"MnaResourceUpdate" code:-4 userInfo:@{NSLocalizedDescriptionKey : @"解压失败"}]];
                }
            } else {
                // 无需解压
                NSError *moveError;
                [[NSFileManager defaultManager] moveItemAtURL:filePath toURL:[NSURL fileURLWithPath:resource.destinationPath] error:&moveError];
                if (moveError) {
                    [self useBackupData:resource];
                    [result finish:[NSError errorWithDomain:@"MnaResourceUpdate" code:-5 userInfo:@{NSLocalizedDescriptionKey : moveError.localizedDescription}]];
                } else {
                    [result finish:nil];
                    [MnaResourceUpdate recordDownloadWithURL:resource.downloadURL.absoluteString filePath:resource.destinationPath expirationDelay:(resource.keepDays * 60 * 60 * 24)];
                }
            }
            
        };
        NSData *resumeData = [self resumeDataForDownloadURL:resource.downloadURL];
        // 有未完成的下载数据则走续传流程
        if ([resumeData isKindOfClass:[NSData class]] && resumeData.length > 0) {
            task = [[MnaResourceUpdate sharedInstance].sessionManager downloadTaskWithResumeData:resumeData progress:downloadProgress destination:downloadDestination completionHandler:downloadCompletionHandler];
        } else {
            NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:resource.downloadURL
                                                                   cachePolicy:NSURLRequestUseProtocolCachePolicy
                                                               timeoutInterval:resource.timeOut > 0 ? resource.timeOut : 20];

            task = [[MnaResourceUpdate sharedInstance].sessionManager downloadTaskWithRequest:request progress:downloadProgress destination:downloadDestination completionHandler:downloadCompletionHandler];
        }
        
        [[MnaResourceUpdate sharedInstance].taskStorage setObject:task forKey:resource.downloadURL];
    }
//    if (task.state == 1) {
        [task resume];
//    }
    return result;
}

+ (BOOL)suspendResource:(MnaResource *)resource {
    if (!resource.downloadURL) {
        return NO;
    }
    NSURLSessionDownloadTask *task = [MnaResourceUpdate sharedInstance].taskStorage[resource.downloadURL];
    if (task) {
        [task cancelByProducingResumeData:^(NSData * _Nullable resumeData) {
            [MnaResourceUpdate saveResumeData:resumeData forDownloadURL:resource.downloadURL];
        }];
    }
    return task;
}

// 取消某任务
+ (void)cancelResource:(MnaResource *)resource {
    if (!resource.downloadURL) {
        return;
    }
    NSURLSessionDownloadTask *task = [MnaResourceUpdate sharedInstance].taskStorage[resource.downloadURL];
    if (task) {
        [task cancel];
    }
}

+ (MnaResourceResult *)obtainReourceWithURL:(NSURL *)downURL {
    if ([downURL.absoluteString containsString:@";"]) {
        NSArray *list = [downURL.absoluteString componentsSeparatedByString:@";"];
        downURL = [NSURL URLWithString:list.firstObject];
    }
    return [self resourceResultForURL:downURL];
}

+ (NSString *)tryGetDestinationPathByURL:(NSURL *)downloadURL {
    MnaResourceResult *result = [self obtainReourceWithURL:downloadURL];
    NSString *path = result.resource.destinationPath;
    return [[NSFileManager defaultManager] fileExistsAtPath:path] ? path : nil;
}

// 清理过期资源
+ (void)cleanExpiredResource {
    NSArray *records = [NSArray arrayWithContentsOfFile:[self plistPath]];
    if (records.count == 0) return;
    NSMutableArray *validRecords = [NSMutableArray new];
    NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
    
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_BACKGROUND, 0), ^{
        BOOL shouldDelete = NO; // 是否发生了删除操作
        for (NSDictionary *record in records) {
            NSTimeInterval expirationTime = [record[@"expirationTime"] doubleValue];
            if (expirationTime > now) {
                [validRecords addObject:record]; // 未过期，保留记录
                continue;
            }
            NSString *filePath = record[@"filePath"];
            if ([[NSFileManager defaultManager] fileExistsAtPath:filePath]) {
                [[NSFileManager defaultManager] removeItemAtPath:filePath error:nil];
            }
            shouldDelete = YES;
        }
        if (shouldDelete) {
            // 更新 plist（只保留未过期的记录）
            [validRecords writeToFile:[self plistPath] atomically:YES];
        }
    });
}

#pragma mark - Private Method
// 记录下载信息的配置文件的路径
+ (NSString *)plistPath {
    NSString *plistPath = [[self downloadDirectory] stringByAppendingPathComponent:@"resourceDataAndPath.plist"];
    if (![[NSFileManager defaultManager] fileExistsAtPath:plistPath]) {
        [[NSFileManager defaultManager] createFileAtPath:plistPath contents:nil attributes:nil];
    }
    return plistPath;
}

// 记录当前下载信息
+ (void)recordDownloadWithURL:(NSString *)url
                     filePath:(NSString *)filePath
              expirationDelay:(NSTimeInterval)delay {
    if (delay <= 0 || !url || !filePath) {
        // delay<=0小表示不删除文件，也就无需记录了
        return;
    }
    NSDate *now = [NSDate date];
    NSDictionary *record = @{
        @"downloadTime" : @(now.timeIntervalSince1970),
        @"filePath" : filePath,
        @"url" : url,
        @"expirationTime" : @(now.timeIntervalSince1970 + delay) // delay 是有效期（秒）
    };
    
    NSMutableArray *records = [NSArray arrayWithContentsOfFile:[self plistPath]].mutableCopy;
    if (!records) records = [NSMutableArray new];
    [records addObject:record];
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        [records writeToFile:[self plistPath] atomically:YES];
    });
}

+ (void)storeResourceResult:(MnaResourceResult *)result forURL:(NSURL *)url {
    @synchronized (self) {
        MnaResourceUpdate *resourceManager = [self sharedInstance];
        [resourceManager.resourceResultStorage setObject:result forKey:url];
    }
}

+ (void)clearResourceResult {
    @synchronized (self) {
        MnaResourceUpdate *resourceManager = [self sharedInstance];
        NSDictionary *tempDic = resourceManager.resourceResultStorage.copy;
        for (NSURL *resourceURL in tempDic) {
            MnaResourceResult *result = tempDic[resourceURL];
            if ([result isKindOfClass:[MnaResourceResult class]] && !result.isUpdating) {
                [resourceManager.resourceResultStorage removeObjectForKey:resourceURL];
            }
        }
    }
}

+ (MnaResourceResult *)resourceResultForURL:(NSURL *)url {
    MnaResourceUpdate *resourceManager = [self sharedInstance];
    return [resourceManager.resourceResultStorage objectForKey:url];
}

+ (void)useBackupData:(MnaResource *)resource {
    if (![NSFileManager.defaultManager fileExistsAtPath:resource.backupPath] || [NSFileManager.defaultManager fileExistsAtPath:resource.destinationPath]) {
        return;
    }
    [[NSFileManager defaultManager] moveItemAtURL:[NSURL fileURLWithPath:resource.backupPath] toURL:[NSURL fileURLWithPath:resource.destinationPath] error:nil];
}

// 保存已经下载的数据，resumeData为nil表示清除
+ (void)saveResumeData:(NSData *)resumeData forDownloadURL:(NSURL *)downloadURL {
    NSString *dirCachepath = [NSTemporaryDirectory() stringByAppendingPathComponent:@"MnaResourceUpdateResumeData"];
    if (![[NSFileManager defaultManager] fileExistsAtPath:dirCachepath]) {
        [[NSFileManager defaultManager] createDirectoryAtPath:dirCachepath withIntermediateDirectories:YES attributes:nil error:nil];
    }
    NSString *urlMd5 = downloadURL.absoluteString.md5String;
    if (!urlMd5) {
        return;
    }
    NSString *path = [dirCachepath stringByAppendingPathComponent:urlMd5];
    if (!resumeData) {
        [[NSFileManager defaultManager] removeItemAtPath:path error:nil];
    } else {
        [resumeData writeToFile:path atomically:YES];
    }
}

+ (NSData *)resumeDataForDownloadURL:(NSURL *)downloadURL {
    NSString *dirCachepath = [NSTemporaryDirectory() stringByAppendingPathComponent:@"MnaResourceUpdateResumeData"];
    NSString *urlMd5 = downloadURL.absoluteString.md5String;
    if (!urlMd5) {
        return nil;
    }
    NSString *path = [dirCachepath stringByAppendingPathComponent:urlMd5];
    NSData *data = [NSData dataWithContentsOfFile:path];
    return data;
}

// 资源下载的文件夹，下载成功后会移动到资源的目标目录
+ (NSString *)downloadDirectory {
    NSString *dirCachepath = [[NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) lastObject] stringByAppendingPathComponent:@"MnaResourceUpdateDownload"];
    if (![[NSFileManager defaultManager] fileExistsAtPath:dirCachepath]) {
        [[NSFileManager defaultManager] createDirectoryAtPath:dirCachepath withIntermediateDirectories:YES attributes:nil error:nil];
    }
    return dirCachepath;
}

@end
