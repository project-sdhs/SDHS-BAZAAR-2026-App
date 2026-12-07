package dev.indoor.map

import android.view.Surface

internal object NativeBridge {
    init { System.loadLibrary("indoor_map") }
    @JvmStatic external fun create(): Long
    @JvmStatic external fun destroy(handle: Long)
    @JvmStatic external fun command(handle: Long, json: String): String
    @JvmStatic external fun attach(handle: Long, surface: Surface): String
    @JvmStatic external fun detach(handle: Long)
    @JvmStatic external fun render(handle: Long): String
}
