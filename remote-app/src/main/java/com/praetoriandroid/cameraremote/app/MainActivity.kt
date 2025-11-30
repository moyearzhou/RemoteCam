package com.praetoriandroid.cameraremote.app

import android.content.ActivityNotFoundException
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.widget.Toast
import com.example.remote_app.MyLogger
import com.praetoriandroid.cameraremote.LiveViewFetcher
import com.praetoriandroid.cameraremote.app.Rpc.ConnectionListener
import com.praetoriandroid.cameraremote.app.Rpc.ResponseHandler
import com.praetoriandroid.cameraremote.rpc.ActTakePictureRequest
import com.praetoriandroid.cameraremote.rpc.ActTakePictureResponse
import com.praetoriandroid.cameraremote.rpc.SetSelfTimerRequest
import com.praetoriandroid.cameraremote.rpc.SimpleResponse
import com.praetoriandroid.cameraremote.rpc.basic.*
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

class MainActivity : FlutterActivity(), ConnectionListener {

    private val TAG = "MainActivity"
    private val CHANNEL = "com.example.remote_app/camera"

    private val UPDATE_INTERVAL: Long = 1000 // 1秒钟

    private val viewModel: MainViewModel by lazy { MainViewModel() }
    private lateinit var methodChannel: MethodChannel

    private val handler by lazy {
        Handler(Looper.getMainLooper())
    }
    private lateinit var updateTask: Runnable

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)

        setupMethodChannel()
        initListener()

        updateTask = object : Runnable {
            override fun run() {
                if (viewModel.cameraViewActive && viewModel.cameraPramsInstantFetch) {
                    viewModel.fetchExposureParam()
                }
                handler.postDelayed(this, UPDATE_INTERVAL)
            }
        }
        // 开始循环任务
        handler.post(updateTask)

        viewModel.initRPC()
    }

    private fun setupMethodChannel() {
        methodChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "connect" -> {
                    handleConnect(result)
                }
                "takeShot" -> {
                    handleTakeShot(result)
                }
                "startLiveView" -> {
                    handleStartLiveView(result)
                }
                "stopLiveView" -> {
                    handleStopLiveView(result)
                }
                "setSelfTimer" -> {
                    val seconds = call.argument<Int>("seconds") ?: 0
                    handleSetSelfTimer(seconds, result)
                }
                "fetchExposureParams" -> {
                    handleFetchExposureParams(result)
                }
                "fetchAvailableIso" -> {
                    handleFetchAvailableIso(result)
                }
                "setExposureCompensation" -> {
                    val value = call.argument<Double>("value")?.toFloat() ?: 0f
                    handleSetExposureCompensation(value, result)
                }
                "openWifiSettings" -> {
                    handleOpenWifiSettings(result)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }

    private fun handleConnect(result: MethodChannel.Result) {
        CoroutineScope(Dispatchers.IO).launch {
            try {
                viewModel.rpc.registerInitCallback(this@MainActivity)
                viewModel.rpc.connect()
                handler.post {
                    result.success(true)
                }
            } catch (e: Exception) {
                handler.post {
                    result.error("CONNECT_ERROR", e.message, null)
                }
            }
        }
    }

    private fun handleTakeShot(result: MethodChannel.Result) {
        CoroutineScope(Dispatchers.IO).launch {
            try {
                viewModel.rpc.sendRequest(
                    ActTakePictureRequest(),
                    "TakeShot",
                    object : ResponseHandler<ActTakePictureResponse> {
                        override fun onSuccess(response: ActTakePictureResponse) {
                            handler.post {
                                result.success(true)
                            }
                        }

                        override fun onFail(e: Throwable) {
                            handler.post {
                                result.error("SHOT_ERROR", e.message, null)
                            }
                        }
                    })
            } catch (e: Exception) {
                handler.post {
                    result.error("SHOT_ERROR", e.message, null)
                }
            }
        }
    }

    private fun handleStartLiveView(result: MethodChannel.Result) {
        startLiveViewStream()
        handler.post {
            result.success(true)
        }
    }

    private fun handleStopLiveView(result: MethodChannel.Result) {
        CoroutineScope(Dispatchers.IO).launch {
            try {
                viewModel.rpc.stopLiveView()
                handler.post {
                    result.success(true)
                }
            } catch (e: Exception) {
                handler.post {
                    result.error("STOP_LIVEVIEW_ERROR", e.message, null)
                }
            }
        }
    }

    private fun handleSetSelfTimer(seconds: Int, result: MethodChannel.Result) {
        viewModel.rpc.sendRequest(
            SetSelfTimerRequest(seconds),
            "SelfTimer",
            object : ResponseHandler<SimpleResponse> {
                override fun onSuccess(response: SimpleResponse) {
                    handler.post {
                        result.success(true)
                    }
                }

                override fun onFail(e: Throwable) {
                    handler.post {
                        result.error("TIMER_ERROR", e.message, null)
                    }
                }
            })
    }

    private fun handleFetchExposureParams(result: MethodChannel.Result) {
        viewModel.fetchExposureParam()
        result.success(true)
    }

    private fun handleFetchAvailableIso(result: MethodChannel.Result) {
        CoroutineScope(Dispatchers.IO).launch {
            try {
                viewModel.rpc.sendRequest(
                    GetAvailableIsoRequest(),
                    "AvailableIso",
                    object : ResponseHandler<AvailableIsoResponse> {
                        override fun onSuccess(response: AvailableIsoResponse) {
                            handler.post {
                                result.success(response.value)
                            }
                        }

                        override fun onFail(e: Throwable) {
                            handler.post {
                                result.error("ISO_ERROR", e.message, null)
                            }
                        }
                    })
            } catch (e: Exception) {
                handler.post {
                    result.error("ISO_ERROR", e.message, null)
                }
            }
        }
    }

    private fun handleSetExposureCompensation(value: Float, result: MethodChannel.Result) {
        CoroutineScope(Dispatchers.IO).launch {
            try {
                viewModel.rpc.sendRequest(
                    SetExposureCompensationRequest(value),
                    "SetEV",
                    object : ResponseHandler<SetExposureCompensationResponse> {
                        override fun onSuccess(response: SetExposureCompensationResponse) {
                            handler.post {
                                result.success(true)
                            }
                        }

                        override fun onFail(e: Throwable) {
                            handler.post {
                                result.error("EV_ERROR", e.message, null)
                            }
                        }
                    })
            } catch (e: Exception) {
                handler.post {
                    result.error("EV_ERROR", e.message, null)
                }
            }
        }
    }

    private fun handleOpenWifiSettings(result: MethodChannel.Result) {
        try {
            val intent = Intent(Settings.ACTION_WIFI_SETTINGS)
            startActivity(intent)
            result.success(true)
        } catch (e: ActivityNotFoundException) {
            result.error("WIFI_ERROR", "无法打开WiFi设置", null)
        }
    }

    private fun initListener() {
        viewModel.isoValue.observeForever {
            handler.post {
                methodChannel.invokeMethod("onIsoChanged", it)
            }
        }

        viewModel.shutterValue.observeForever {
            handler.post {
                methodChannel.invokeMethod("onShutterSpeedChanged", it)
            }
        }

        viewModel.apertureValue.observeForever {
            handler.post {
                methodChannel.invokeMethod("onApertureChanged", it)
            }
        }

        viewModel.evValue.observeForever {
            handler.post {
                methodChannel.invokeMethod("onEvChanged", it)
            }
        }

        viewModel.wbValue.observeForever { wb ->
            handler.post {
                val wbText = if (wb.colorTemperature > 0) {
                    wb.colorTemperature.toString()
                } else {
                    wb.whiteBalanceMode
                }
                methodChannel.invokeMethod("onWhiteBalanceChanged", wbText)
            }
        }

        viewModel.focusValue.observeForever {
            handler.post {
                methodChannel.invokeMethod("onFocusModeChanged", it)
            }
        }
    }

    override fun onConnected() {
        handler.post {
            methodChannel.invokeMethod("onConnectionStatusChanged", true)
            showToast("连接成功")
        }
        viewModel.onConnected()
        
        // 自动开始实时预览（直接启动原生的实时预览）
        startLiveViewStream()
    }
    
    private var frameCount = 0
    private var errorCount = 0
    
    private fun startLiveViewStream() {
        frameCount = 0
        errorCount = 0
        MyLogger.d("Starting live view stream...")

        CoroutineScope(Dispatchers.IO).launch {
            try {
                viewModel.rpc.startLiveView(object : Rpc.LiveViewCallback {
                    override fun onNextFrame(frame: LiveViewFetcher.Frame) {
                        frameCount++
                        errorCount = 0 // 重置错误计数
                        
                        // 每30帧打印一次日志
                        if (frameCount % 30 == 0) {
                            MyLogger.d("Received frame #$frameCount, size: ${frame.size}")
                        }
                        
                        // 确保在主线程发送帧数据到 Flutter
                        handler.post {
                            try {
                                // 发送帧数据到 Flutter (注意：这里发送的是完整的 buffer)
                                val frameData = frame.buffer.copyOf(frame.size)
                                methodChannel.invokeMethod("onLiveViewFrame", frameData)
                            } catch (e: Exception) {
                                MyLogger.e("Error sending frame to Flutter: $e")
                            }
                        }
                    }

                    override fun onError(e: Throwable) {
                        errorCount++
                        MyLogger.e("Live view error #$errorCount: $e")
                        
                        // 如果错误次数过多（超过10次），才停止实时预览
                        if (errorCount > 10) {
                            MyLogger.e("Too many errors, stopping live view")
                            viewModel.rpc.stopLiveView()
                            handler.post {
                                showToast("实时预览出错，请重新连接")
                            }
                        } else {
                            // 少量错误不停止，继续尝试（ParseException 可能是偶发的）
                            MyLogger.d("Continuing despite error...")
                        }
                    }
                })
            } catch (e: Exception) {
                MyLogger.e("Failed to start live view: $e")
                e.printStackTrace()
            }
        }
    }

    override fun onConnectionFailed(e: Throwable) {
        handler.post {
            methodChannel.invokeMethod("onConnectionStatusChanged", false)
        }
        viewModel.onConnectionFailed(e)
    }

    override fun onStop() {
        super.onStop()
        viewModel.stopPause(this)
        viewModel.cameraViewActive = false
    }

    private fun showToast(msg: String) {
        handler.post {
            Toast.makeText(this@MainActivity, msg, Toast.LENGTH_SHORT).show()
        }
    }

    override fun onDestroy() {
        super.onDestroy()
        handler.removeCallbacks(updateTask)
        MyLogger.e("=================应用被杀死")
    }
}
