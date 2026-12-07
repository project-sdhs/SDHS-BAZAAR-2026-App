package dev.indoor.map

import android.content.Context
import android.graphics.SurfaceTexture
import android.view.GestureDetector
import android.view.Choreographer
import android.view.MotionEvent
import android.view.ScaleGestureDetector
import android.view.Surface
import android.view.TextureView
import android.widget.FrameLayout
import org.json.JSONObject

/** UI-thread-only view. No search controls, labels, dialogs or host business logic. */
class IndoorMapView(context: Context) : FrameLayout(context), TextureView.SurfaceTextureListener {
    private var handle = NativeBridge.create()
    private var attached = false
    private var surface: Surface? = null
    private val texture = TextureView(context)
    var onSpaceClick: (String?) -> Unit = {}
    var onError: (String) -> Unit = {}
    var onSurfaceReady: () -> Unit = {}
    /** Raw room_markers value, emitted once after each successful dirty frame. */
    var onRoomMarkers: ((String) -> Unit)? = null
    private var roomMarkerScope: String? = null
    fun setRoomMarkerScope(scope: String?) {
        require(scope == null || scope == "active_floor" || scope == "rendered")
        roomMarkerScope = scope
        if (scope != null) requestFrame()
    }
    val surfaceReady: Boolean get() = attached && texture.width > 0 && texture.height > 0
    private var multiTouch = false
    private var previousCenter: Pair<Float,Float>? = null
    private val choreographer = Choreographer.getInstance()
    private var framePending = false
    private val frameCallback = Choreographer.FrameCallback {
        framePending = false
        drawMap()
    }

    private val scale = ScaleGestureDetector(context, object : ScaleGestureDetector.SimpleOnScaleGestureListener() {
        override fun onScale(detector: ScaleGestureDetector): Boolean {
            command(JSONObject().put("type", "zoom").put("factor", detector.scaleFactor).toString())
            return true
        }
    }).apply { isQuickScaleEnabled = false } // One-finger drag is always orbit, never double-tap-drag zoom.
    private val gestures = GestureDetector(context, object : GestureDetector.SimpleOnGestureListener() {
        override fun onDown(e: MotionEvent) = true
        override fun onSingleTapUp(e: MotionEvent): Boolean {
            if (!scale.isInProgress && !multiTouch) {
                performClick()
                command(JSONObject().put("type", "pick").put("x", e.x).put("y", e.y).toString())
            }
            return true
        }
        override fun onScroll(e1: MotionEvent?, e2: MotionEvent, distanceX: Float, distanceY: Float): Boolean {
            if (!scale.isInProgress && !multiTouch && e2.pointerCount == 1) {
                val sensitivity = 180f / minOf(texture.width, texture.height).coerceAtLeast(1)
                command(JSONObject().put("type", "orbit").put("yaw", -distanceX * sensitivity).put("pitch", distanceY * sensitivity).toString())
            }
            return true
        }
    })
    init {
        texture.surfaceTextureListener = this
        addView(texture, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT))
        // Events are view-local physical pixels, matching the Rust viewport.
        texture.setOnTouchListener { _, event ->
            if (event.actionMasked == MotionEvent.ACTION_DOWN) { multiTouch = false; previousCenter = null }
            if (event.pointerCount >= 2) {
                multiTouch = true
                val center = Pair((event.getX(0)+event.getX(1))*0.5f,(event.getY(0)+event.getY(1))*0.5f)
                if (event.actionMasked == MotionEvent.ACTION_MOVE) previousCenter?.let { previous ->
                    command(JSONObject().put("type","pan").put("dx",center.first-previous.first).put("dy",center.second-previous.second).toString())
                }
                previousCenter = if (event.actionMasked == MotionEvent.ACTION_POINTER_UP) null else center
            }
            parent?.requestDisallowInterceptTouchEvent(event.actionMasked != MotionEvent.ACTION_UP && event.actionMasked != MotionEvent.ACTION_CANCEL)
            scale.onTouchEvent(event)
            gestures.onTouchEvent(event)
            true
        }
    }
    override fun performClick(): Boolean { super.performClick(); return true }

    fun command(json: String): String {
        check(handle != 0L) { "IndoorMapView is disposed" }
        val response = NativeBridge.command(handle, json)
        if (consume(response)) {
            val type = JSONObject(response).optJSONObject("value")?.optString("type")
            if (type != "anchor" && type != "state" && type != "room_markers") requestFrame()
        }
        return response
    }
    private fun consume(reply: String): Boolean {
        val result = JSONObject(reply)
        if (!result.optBoolean("ok")) { onError(result.optString("error")); return false }
        val value = result.optJSONObject("value")
        if (value?.optString("type") == "selection") onSpaceClick(value.optJSONObject("space")?.getString("id"))
        return true
    }
    private fun drawMap(): Boolean {
        if (!attached || handle == 0L || !consume(NativeBridge.render(handle))) return false
        val scope = roomMarkerScope
        val callback = onRoomMarkers
        if (scope != null && callback != null) {
            val reply = NativeBridge.command(handle, JSONObject().put("type", "room_markers").put("scope", scope).toString())
            if (consume(reply)) callback(JSONObject(reply).getJSONObject("value").toString())
        }
        return true
    }
    // Pinch emits pan and zoom, often multiple times per display interval.
    // Apply commands immediately, but submit only their final state at vsync.
    private fun requestFrame() {
        if (attached && handle != 0L && !framePending) {
            framePending = true
            choreographer.postFrameCallback(frameCallback)
        }
    }
    private fun resize(width: Int, height: Int) {
        if (handle != 0L && width > 0 && height > 0) {
            consume(NativeBridge.command(handle, """{"type":"resize","width":$width,"height":$height}"""))
            requestFrame()
        }
    }
    private fun attachSurface() {
        if (handle == 0L || attached || !texture.isAvailable || !isAttachedToWindow || windowVisibility != VISIBLE) return
        resize(texture.width, texture.height)
        val newSurface = Surface(texture.surfaceTexture)
        surface = newSurface
        attached = consume(NativeBridge.attach(handle, newSurface))
        if (!attached) { newSurface.release(); surface = null }
        if (attached) {
            if (drawMap()) onSurfaceReady() else detachSurface()
        }
    }
    private fun detachSurface() {
        choreographer.removeFrameCallback(frameCallback)
        framePending = false
        if (handle != 0L) NativeBridge.detach(handle)
        attached = false
        surface?.release()
        surface = null
    }
    override fun onSurfaceTextureAvailable(t: SurfaceTexture, width: Int, height: Int) { attachSurface() }
    override fun onSurfaceTextureSizeChanged(t: SurfaceTexture, width: Int, height: Int) { resize(width, height) }
    override fun onSurfaceTextureDestroyed(t: SurfaceTexture): Boolean { detachSurface(); return true }
    override fun onSurfaceTextureUpdated(t: SurfaceTexture) = Unit
    override fun onAttachedToWindow() { super.onAttachedToWindow(); attachSurface() }
    override fun onDetachedFromWindow() { detachSurface(); super.onDetachedFromWindow() }
    override fun onWindowVisibilityChanged(visibility: Int) {
        super.onWindowVisibilityChanged(visibility)
        if (visibility == VISIBLE) attachSurface() else detachSurface()
    }
    fun dispose() {
        detachSurface()
        if (handle != 0L) NativeBridge.destroy(handle)
        handle = 0L
        onSpaceClick = {}; onError = {}; onSurfaceReady = {}; onRoomMarkers = null; roomMarkerScope = null
    }
}
