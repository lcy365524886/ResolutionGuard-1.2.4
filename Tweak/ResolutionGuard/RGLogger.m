#import "RGLogger.h"
#import <unistd.h>

static NSString *const RGLogLock = @"ResolutionGuardLogLock";

static NSString *RGLogPath(void) {
    return [@"/var/mobile/Library/Logs" stringByAppendingPathComponent:@"ResolutionGuard.log"];
}

void RGLogReset(void) {
    @synchronized (RGLogLock) {
        [[NSFileManager defaultManager] removeItemAtPath:RGLogPath() error:nil];
    }
}

void RGLog(NSString *format, ...) {
    va_list ap;
    va_start(ap, format);
    NSString *msg = [[NSString alloc] initWithFormat:format arguments:ap];
    va_end(ap);

    NSLog(@"[RG] %@", msg);

    @synchronized (RGLogLock) {
        NSString *path = RGLogPath();
        NSFileManager *fm = [NSFileManager defaultManager];
        NSString *dir = [path stringByDeletingLastPathComponent];
        if (![fm fileExistsAtPath:dir]) {
            [fm createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
        }
        NSString *line = [NSString stringWithFormat:@"%@ pid=%d %@\n",
                          [NSDate date], getpid(), msg];
        NSMutableData *data = [NSMutableData data];
        NSData *existing = [fm contentsAtPath:path];
        if (existing) [data appendData:existing];
        [data appendData:[line dataUsingEncoding:NSUTF8StringEncoding]];
        [data writeToFile:path atomically:YES];
    }
}
