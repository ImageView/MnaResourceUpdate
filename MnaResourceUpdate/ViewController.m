//
//  ViewController.m
//  MnaResourceUpdate
//
//  Created by 调包侠 on 2025/3/10.
//

#import "ViewController.h"
#import "MnaResourceUpdate.h"

@interface ViewController ()

@end

@implementation ViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor whiteColor];
    NSURL *audioUrl = [NSURL URLWithString:@""];

    MnaResource *resource = [[MnaResource alloc] initWithDownloadURL:audioUrl];
    MnaResourceResult *updateResult = [MnaResourceUpdate updateResource:resource];
    [updateResult addObserverWithProgress:nil complete:^(MnaResource * _Nonnull resource, NSError * _Nonnull error) {
        NSTimeInterval finishTime = [[NSDate date] timeIntervalSince1970];
        NSLog(@"123");
    }];
}


@end
