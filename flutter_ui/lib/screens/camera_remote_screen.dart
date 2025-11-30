import 'dart:async';
import 'package:flutter/material.dart';
import '../services/camera_service.dart';
import '../widgets/live_view_widget.dart';
import '../widgets/camera_controls_widget.dart';
import '../widgets/exposure_params_widget.dart';
import '../widgets/connection_dialog.dart';

class CameraRemoteScreen extends StatefulWidget {
  const CameraRemoteScreen({super.key});

  @override
  State<CameraRemoteScreen> createState() => _CameraRemoteScreenState();
}

class _CameraRemoteScreenState extends State<CameraRemoteScreen> {
  final CameraService _cameraService = CameraService();
  bool _isConnecting = true;
  bool _showConnectionError = false;
  bool _shotEnabled = false;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
    _setupListeners();
  }

  void _initializeCamera() async {
    setState(() {
      _isConnecting = true;
      _showConnectionError = false;
    });

    try {
      await _cameraService.connect();
      
      // 连接成功后启动实时预览
      await _cameraService.startLiveView();

      // 连接成功后立即获取曝光参数
      await _cameraService.fetchExposureParams();
      
      setState(() {
        _isConnecting = false;
        _shotEnabled = true;
      });
      
      // 启动定期更新曝光参数（每2秒更新一次）
      _startPeriodicUpdate();
    } catch (e) {
      setState(() {
        _isConnecting = false;
        _showConnectionError = true;
      });
    }
  }
  
  Timer? _updateTimer;
  
  void _startPeriodicUpdate() {
    // _updateTimer?.cancel();
    // _updateTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
    //   // 定期获取曝光参数
    //   _cameraService.fetchExposureParams();
    // });
  }

  void _setupListeners() {
    _cameraService.connectionStatus.addListener(() {
      setState(() {
        _shotEnabled = _cameraService.connectionStatus.value;
      });
    });
  }

  void _handleShot() async {
    if (!_shotEnabled) return;

    setState(() {
      _shotEnabled = false;
    });

    try {
      await _cameraService.takeShot();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('拍摄失败: $e')),
      );
    } finally {
      setState(() {
        _shotEnabled = true;
      });
    }
  }

  void _reconnect() {
    _initializeCamera();
  }

  void _openWifiSettings() async {
    try {
      await _cameraService.openWifiSettings();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('无法打开WiFi设置')),
      );
    }
  }

  void _openSettings() {
    Navigator.pushNamed(context, '/settings');
  }

  @override
  void dispose() {
    _updateTimer?.cancel();
    _cameraService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // 实时预览画面
          LiveViewWidget(cameraService: _cameraService),

          // 顶部工具栏
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Container(
                padding: const EdgeInsets.all(8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.more_vert, color: Colors.white),
                      onPressed: _openSettings,
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 曝光参数显示区域
          Positioned(
            left: 0,
            right: 0,
            bottom: 120,
            child: ExposureParamsWidget(cameraService: _cameraService),
          ),

          // 底部控制按钮
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              child: CameraControlsWidget(
                shotEnabled: _shotEnabled,
                onShot: _handleShot,
                onSelfTimerChanged: (value) {
                  _cameraService.setSelfTimer(value);
                },
              ),
            ),
          ),

          // 加载进度指示器
          if (_isConnecting)
            Container(
              color: Colors.black87,
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text(
                      '正在连接相机...',
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),

          // 连接错误对话框
          if (_showConnectionError)
            ConnectionDialog(
              onReconnect: _reconnect,
              onWifiSettings: _openWifiSettings,
            ),
        ],
      ),
    );
  }
}

