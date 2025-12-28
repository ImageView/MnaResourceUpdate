//
//  NSString+MnaResource.m
//  MnaResourceUpdate
//
//  Created by 调包侠 on 2025/3/10.
//

#import "NSString+MnaResource.h"
#import "NSData+MnaResource.h"

@implementation NSString (MnaResource)

- (NSString *)md5String {
    return [[self dataUsingEncoding:NSUTF8StringEncoding] md5String];
}

@end
