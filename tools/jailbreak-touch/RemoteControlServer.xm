#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <sys/socket.h>
#import <netinet/in.h>
#import <arpa/inet.h>
#import <unistd.h>
#import <errno.h>
#import <math.h>
#import <string.h>
#import "TouchSimulator.h"

#define IM_TOUCH_PORT 17891
#define IM_MAX_LINE 8192
static dispatch_queue_t IMTouchQueue;
static BOOL IMFingerDown = NO;
static CGFloat IMLastX = 0, IMLastY = 0;

static BOOL IMWriteJSON(int fd, NSDictionary *value) {
    NSData *data = [NSJSONSerialization dataWithJSONObject:value options:0 error:nil];
    if (!data) return NO;
    NSMutableData *frame = [data mutableCopy];
    const uint8_t newline = '\n';
    [frame appendBytes:&newline length:1];
    const uint8_t *bytes = frame.bytes;
    NSUInteger left = frame.length;
    while (left) {
        ssize_t sent = send(fd, bytes, left, 0);
        if (sent <= 0) return NO;
        bytes += sent;
        left -= (NSUInteger)sent;
    }
    return YES;
}

static BOOL IMHandleCommand(int fd, NSDictionary *command) {
    NSString *kind = command[@"kind"];
    if ([kind isEqualToString:@"hello"])
        return IMWriteJSON(fd, @{@"ok": @YES, @"service": @"iphoneMirror.jailbreak_touch.v1", @"maxPointers": @1});
    if ([kind isEqualToString:@"reset"]) {
        dispatch_sync(IMTouchQueue, ^{
            if (IMFingerDown) simulateTouch(TOUCH_UP, IMLastX, IMLastY);
            simulateTouchHandReset();
            IMFingerDown = NO;
        });
        return IMWriteJSON(fd, @{@"ok": @YES});
    }
    if (![kind isEqualToString:@"touch"]) {
        IMWriteJSON(fd, @{@"ok": @NO, @"error": @"unsupported_command"});
        return NO;
    }
    NSString *action = command[@"action"];
    NSNumber *nx = command[@"x"], *ny = command[@"y"];
    if (![action isKindOfClass:[NSString class]] || ![nx isKindOfClass:[NSNumber class]] ||
        ![ny isKindOfClass:[NSNumber class]]) {
        IMWriteJSON(fd, @{@"ok": @NO, @"error": @"invalid_touch"});
        return NO;
    }
    double x = nx.doubleValue, y = ny.doubleValue;
    if (!isfinite(x) || !isfinite(y) || x < 0 || x > 1 || y < 0 || y > 1) {
        IMWriteJSON(fd, @{@"ok": @NO, @"error": @"invalid_coordinates"});
        return NO;
    }
    __block BOOL valid = YES;
    dispatch_sync(IMTouchQueue, ^{
        CGSize size = UIScreen.mainScreen.bounds.size;
        CGFloat px = (CGFloat)(x * size.width), py = (CGFloat)(y * size.height);
        if ([action isEqualToString:@"down"]) {
            if (IMFingerDown) {
                simulateTouch(TOUCH_UP, IMLastX, IMLastY);
                simulateTouchHandReset();
            }
            simulateTouch(TOUCH_DOWN, px, py);
            IMFingerDown = YES;
        } else if ([action isEqualToString:@"move"]) {
            if (!IMFingerDown) { valid = NO; return; }
            simulateTouch(TOUCH_MOVE, px, py);
        } else if ([action isEqualToString:@"up"]) {
            if (IMFingerDown) simulateTouch(TOUCH_UP, px, py);
            IMFingerDown = NO;
        } else { valid = NO; return; }
        IMLastX = px; IMLastY = py;
    });
    if (!valid) {
        IMWriteJSON(fd, @{@"ok": @NO, @"error": @"invalid_touch_state"});
        return NO;
    }
    return IMWriteJSON(fd, @{@"ok": @YES});
}

static void IMServeClient(int fd) {
    int noSigPipe = 1;
    setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &noSigPipe, sizeof(noSigPipe));
    NSMutableData *buffer = [NSMutableData data];
    uint8_t chunk[2048];
    while (YES) {
        ssize_t count = recv(fd, chunk, sizeof(chunk), 0);
        if (count <= 0) break;
        [buffer appendBytes:chunk length:(NSUInteger)count];
        if (buffer.length > IM_MAX_LINE) break;
        while (YES) {
            const uint8_t *bytes = buffer.bytes;
            const uint8_t *newline = memchr(bytes, '\n', buffer.length);
            if (!newline) break;
            NSUInteger length = (NSUInteger)(newline - bytes);
            NSData *line = [NSData dataWithBytes:bytes length:length];
            [buffer replaceBytesInRange:NSMakeRange(0, length + 1) withBytes:NULL length:0];
            if (!line.length) continue;
            id object = [NSJSONSerialization JSONObjectWithData:line options:0 error:nil];
            if (![object isKindOfClass:[NSDictionary class]] || !IMHandleCommand(fd, object)) {
                close(fd); return;
            }
        }
    }
    dispatch_sync(IMTouchQueue, ^{
        if (IMFingerDown) simulateTouch(TOUCH_UP, IMLastX, IMLastY);
        simulateTouchHandReset();
        IMFingerDown = NO;
    });
    close(fd);
}

static void IMStartServer(void) {
    int server = socket(AF_INET, SOCK_STREAM, 0);
    if (server < 0) return;
    int reuse = 1, noSigPipe = 1;
    setsockopt(server, SOL_SOCKET, SO_REUSEADDR, &reuse, sizeof(reuse));
    setsockopt(server, SOL_SOCKET, SO_NOSIGPIPE, &noSigPipe, sizeof(noSigPipe));
    struct sockaddr_in address = {0};
    address.sin_len = sizeof(address);
    address.sin_family = AF_INET;
    address.sin_port = htons(IM_TOUCH_PORT);
    address.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    if (bind(server, (struct sockaddr *)&address, sizeof(address)) != 0 || listen(server, 1) != 0) {
        close(server);
        NSLog(@"iPhoneMirrorTouch: bind/listen failed on %d (%d)", IM_TOUCH_PORT, errno);
        return;
    }
    NSLog(@"iPhoneMirrorTouch: USBMux endpoint listening on 127.0.0.1:%d", IM_TOUCH_PORT);
    while (YES) {
        int client = accept(server, NULL, NULL);
        if (client < 0) { if (errno == EINTR) continue; usleep(250000); continue; }
        IMServeClient(client);
    }
}

__attribute__((constructor))
static void IMRemoteTouchInit(void) {
    IMTouchQueue = dispatch_queue_create("com.iphonemirror.jailbreak-touch.events", DISPATCH_QUEUE_SERIAL);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INTERACTIVE, 0), ^{ IMStartServer(); });
    });
}
