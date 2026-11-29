#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN
/** Main-thread-only. Rust draws only the map; put host UI above this view. */
@interface IndoorMapView : UIView
@property(nonatomic, copy, nullable) void (^onSpaceClick)(NSString * _Nullable spaceID);
@property(nonatomic, copy, nullable) void (^onError)(NSString *message);
@property(nonatomic, copy, nullable) void (^onSurfaceReady)(void);
@property(nonatomic, readonly) BOOL surfaceReady;
/** nil disables all marker queries; active_floor or rendered enables them. */
@property(nonatomic, copy, nullable) NSString *roomMarkerScope;
@property(nonatomic, copy, nullable) void (^onRoomMarkers)(NSString *frameJSON);
- (NSString *)command:(NSString *)json;
- (void)dispose;
@end
NS_ASSUME_NONNULL_END
