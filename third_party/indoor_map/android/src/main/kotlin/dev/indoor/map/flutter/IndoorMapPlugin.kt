package dev.indoor.map.flutter

import android.content.Context
import android.view.View
import dev.indoor.map.IndoorMapView
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

class IndoorMapPlugin : FlutterPlugin {
    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val messenger = binding.binaryMessenger
        binding.platformViewRegistry.registerViewFactory("indoor_map/view", object : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
            override fun create(context: Context, viewId: Int, args: Any?): PlatformView = MapPlatformView(context, viewId, messenger)
        })
    }
    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) = Unit
}

private class MapPlatformView(context: Context, id: Int, messenger: BinaryMessenger) : PlatformView {
    private val map = IndoorMapView(context)
    private val channel = MethodChannel(messenger, "indoor_map/$id")
    private val waiting = mutableListOf<MethodChannel.Result>()
    private var markerSubscription = 0
    private fun completeReady(error: String? = null) {
        val pending = waiting.toList(); waiting.clear()
        pending.forEach { if (error == null) it.success(null) else it.error("indoor_map", error, null) }
    }
    init {
        map.onSpaceClick = { channel.invokeMethod("spaceClick", it) }
        map.onError = { completeReady(it); channel.invokeMethod("error", it) }
        map.onSurfaceReady = { completeReady() }
        map.onRoomMarkers = { channel.invokeMethod("roomMarkers", mapOf("subscription" to markerSubscription, "frame" to it)) }
        channel.setMethodCallHandler { call, result ->
            if (call.method == "command") {
                try { result.success(map.command(call.arguments as String)) }
                catch (e: Exception) { result.error("indoor_map", e.message, null) }
            } else if (call.method == "setRoomMarkerScope") {
                try {
                    val scope = call.argument<String>("scope")
                    require(scope == null || scope == "active_floor" || scope == "rendered")
                    markerSubscription = call.argument<Int>("subscription") ?: 0
                    map.setRoomMarkerScope(scope)
                    result.success(null)
                } catch (e: Exception) { result.error("indoor_map", e.message, null) }
            } else if (call.method == "waitUntilReady") {
                if (map.surfaceReady) result.success(null) else waiting.add(result)
            } else result.notImplemented()
        }
    }
    override fun getView(): View = map
    override fun dispose() { completeReady("Map disposed"); channel.setMethodCallHandler(null); map.dispose() }
}
