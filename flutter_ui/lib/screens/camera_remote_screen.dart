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
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 实时预览画面 - 无边框
          Positioned.fill(
            child: LiveViewWidget(cameraService: _cameraService),
          ),

          // 顶部工具栏 - 精致图标
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildTopIcon(Icons.bluetooth_outlined),
                    _buildTopIcon(Icons.aspect_ratio_outlined),
                    _buildTopIcon(Icons.settings_outlined),
                    _buildTopIcon(Icons.auto_fix_high_outlined),
                    _buildTopIcon(Icons.more_horiz, onTap: _openSettings),
                  ],
                ),
              ),
            ),
          ),

          // 曝光参数显示区域 - 底部横向排列
          Positioned(
            left: 0,
            right: 0,
            bottom: 100,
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
                onOpenCamGallery: (value) {
                  _openCameraGallery();
                },
              ),
            ),
          ),

          // 加载进度指示器
          if (_isConnecting)
            Container(
              color: Colors.black87,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 32,
                      height: 32,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.5,
                        color: Colors.white.withOpacity(0.8),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      '正在连接相机...',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        fontWeight: FontWeight.w300,
                        letterSpacing: 0.5,
                      ),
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

  Widget _buildTopIcon(IconData icon, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Expanded(
        child: Container(
          width: 40,
          height: 40,
          child: Icon(
            icon,
            color: Colors.white.withOpacity(0.9),
            size: 20,
          ),
        ),
      ),
    );
  }

  void _openCameraGallery() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('打开相册功能暂未实现')),
    );

    // _cameraService.fetchAvailableIso();
  }
}

