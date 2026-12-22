#import <UserNotifications/UserNotifications.h>
#import <Foundation/Foundation.h>
#include <stdbool.h>
#import <dispatch/dispatch.h>

// Keep macOS reminders alive after the WebView exits. All scheduling rules live in Vue.
@interface ShixuDelegate : NSObject <UNUserNotificationCenterDelegate>
@end
@implementation ShixuDelegate
- (void)userNotificationCenter:(UNUserNotificationCenter *)center
       willPresentNotification:(UNNotification *)notification
         withCompletionHandler:(void (^)(UNNotificationPresentationOptions))completion {
    completion(UNNotificationPresentationOptionBanner | UNNotificationPresentationOptionSound);
}
@end

bool shixu_schedule(const unsigned char *bytes, size_t size) {
    @autoreleasepool {
        NSArray *items = [NSJSONSerialization JSONObjectWithData:[NSData dataWithBytes:bytes length:size]
                                                         options:0 error:nil];
        UNUserNotificationCenter *center = UNUserNotificationCenter.currentNotificationCenter;
        static ShixuDelegate *delegate;
        if (!delegate) delegate = [ShixuDelegate new];
        center.delegate = delegate;
        [center removeAllPendingNotificationRequests];
        [center removeAllDeliveredNotifications];
        if (!items.count) return true;
        dispatch_semaphore_t ready = dispatch_semaphore_create(0);
        __block BOOL ok = NO;
        [center requestAuthorizationWithOptions:UNAuthorizationOptionAlert | UNAuthorizationOptionSound
                             completionHandler:^(BOOL granted, NSError *error) {
            ok = granted;
            dispatch_semaphore_signal(ready);
        }];
        if (dispatch_semaphore_wait(ready, dispatch_time(DISPATCH_TIME_NOW, 60LL*NSEC_PER_SEC)) || !ok) return false;
        for (NSDictionary *item in items) {
            NSDate *date = [NSDate dateWithTimeIntervalSince1970:[item[@"at"] doubleValue]/1000.0];
            if (date.timeIntervalSinceNow <= 0) continue;
            UNMutableNotificationContent *content = [UNMutableNotificationContent new];
            content.title = item[@"title"];
            content.body = item[@"body"];
            content.sound = UNNotificationSound.defaultSound;
            NSDateComponents *parts = [NSCalendar.currentCalendar components:NSCalendarUnitYear|NSCalendarUnitMonth|NSCalendarUnitDay|NSCalendarUnitHour|NSCalendarUnitMinute|NSCalendarUnitSecond fromDate:date];
            UNCalendarNotificationTrigger *trigger = [UNCalendarNotificationTrigger triggerWithDateMatchingComponents:parts repeats:NO];
            [center addNotificationRequest:[UNNotificationRequest requestWithIdentifier:NSUUID.UUID.UUIDString content:content trigger:trigger] withCompletionHandler:nil];
        }
        return true;
    }
}
