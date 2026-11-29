#import "IndoorMapPlugin.h"
#import <IndoorMapNative/IndoorMapNative.h>

@interface IndoorMapPlatformView : NSObject<FlutterPlatformView>
- (instancetype)initWithFrame:(CGRect)frame identifier:(int64_t)identifier messenger:(NSObject<FlutterBinaryMessenger> *)messenger;
@end
@implementation IndoorMapPlatformView {
    IndoorMapView *_map;
    FlutterMethodChannel *_channel;
    NSMutableArray *_waiting;
    NSNumber *_markerSubscription;
}
- (instancetype)initWithFrame:(CGRect)frame identifier:(int64_t)identifier messenger:(NSObject<FlutterBinaryMessenger> *)messenger {
    if ((self = [super init])) {
        _map = [[IndoorMapView alloc] initWithFrame:frame];
        _waiting = [NSMutableArray array];
        _channel = [FlutterMethodChannel methodChannelWithName:[NSString stringWithFormat:@"indoor_map/%lld", identifier] binaryMessenger:messenger];
        __weak IndoorMapPlatformView *weakSelf = self;
        _map.onSpaceClick = ^(NSString *spaceID) { [weakSelf send:@"spaceClick" value:spaceID]; };
        _map.onError = ^(NSString *error) { [weakSelf completeReady:error]; [weakSelf send:@"error" value:error]; };
        _map.onSurfaceReady = ^{ [weakSelf completeReady:nil]; };
        _map.onRoomMarkers = ^(NSString *frame) {
            IndoorMapPlatformView *owner = weakSelf;
            if (owner) [owner send:@"roomMarkers" value:@{@"subscription":owner->_markerSubscription ?: @0, @"frame":frame}];
        };
        [_channel setMethodCallHandler:^(FlutterMethodCall *call, FlutterResult result) {
            IndoorMapPlatformView *strongSelf = weakSelf;
            if (!strongSelf) { result([FlutterError errorWithCode:@"disposed" message:@"Map disposed" details:nil]); return; }
            if ([call.method isEqual:@"command"] && [call.arguments isKindOfClass:NSString.class]) result([strongSelf->_map command:call.arguments]);
            else if ([call.method isEqual:@"setRoomMarkerScope"] && [call.arguments isKindOfClass:NSDictionary.class]) {
                id scope = call.arguments[@"scope"];
                if (scope == NSNull.null) scope = nil;
                if (scope && ![scope isEqual:@"active_floor"] && ![scope isEqual:@"rendered"]) {
                    result([FlutterError errorWithCode:@"indoor_map" message:@"Invalid marker scope" details:nil]); return;
                }
                strongSelf->_markerSubscription = call.arguments[@"subscription"];
                strongSelf->_map.roomMarkerScope = scope;
                result(nil);
            }
            else if ([call.method isEqual:@"waitUntilReady"]) {
                if (strongSelf->_map.surfaceReady) result(nil);
                else [strongSelf->_waiting addObject:[result copy]];
            }
            else result(FlutterMethodNotImplemented);
        }];
    }
    return self;
}
- (void)send:(NSString *)method value:(id)value { [_channel invokeMethod:method arguments:value]; }
- (void)completeReady:(NSString *)error {
    NSArray *pending = [_waiting copy]; [_waiting removeAllObjects];
    for (id callback in pending) ((FlutterResult)callback)(error ? [FlutterError errorWithCode:@"indoor_map" message:error details:nil] : nil);
}
- (UIView *)view { return _map; }
- (void)dealloc { [self completeReady:@"Map disposed"]; [_channel setMethodCallHandler:nil]; [_map dispose]; }
@end

@interface IndoorMapFactory : NSObject<FlutterPlatformViewFactory>
- (instancetype)initWithMessenger:(NSObject<FlutterBinaryMessenger> *)messenger;
@end
@implementation IndoorMapFactory {
    NSObject<FlutterBinaryMessenger> *_messenger;
}
- (instancetype)initWithMessenger:(NSObject<FlutterBinaryMessenger> *)messenger { if ((self = [super init])) _messenger = messenger; return self; }
- (NSObject<FlutterMessageCodec> *)createArgsCodec { return FlutterStandardMessageCodec.sharedInstance; }
- (NSObject<FlutterPlatformView> *)createWithFrame:(CGRect)frame viewIdentifier:(int64_t)viewId arguments:(id)args {
    return [[IndoorMapPlatformView alloc] initWithFrame:frame identifier:viewId messenger:_messenger];
}
@end

@implementation IndoorMapPlugin
+ (void)registerWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar {
    [registrar registerViewFactory:[[IndoorMapFactory alloc] initWithMessenger:registrar.messenger] withId:@"indoor_map/view"];
}
@end
