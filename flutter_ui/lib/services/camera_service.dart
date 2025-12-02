import 'package:flutter/foundation.dart';
import 'package:sony_camera_remote/sony_camera_remote.dart';
import 'package:app_settings/app_settings.dart';

/// 相机服务 - 使用纯 Dart 实现
class CameraService {
  final _api = CameraRemoteApi();
  
  final ValueNotifier<bool> connectionStatus = ValueNotifier<bool>(false);
  final ValueNotifier<Uint8List?> liveViewFrame = ValueNotifier<Uint8List?>(null);
  
  // 曝光参数
  final ValueNotifier<String> isoValue = ValueNotifier<String>('-');
  final ValueNotifier<String> shutterValue = ValueNotifier<String>('-');
  final ValueNotifier<String> apertureValue = ValueNotifier<String>('-');
  final ValueNotifier<String> evValue = ValueNotifier<String>('-');
  final ValueNotifier<String> wbValue = ValueNotifier<String>('-');
  final ValueNotifier<String> focusValue = ValueNotifier<String>('-');
  final ValueNotifier<String> availableIso = ValueNotifier<String>('');

  int _frameCount = 0;
  DateTime _lastFrameTime = DateTime.now();

  CameraService() {
    _setupConnectionListener();
  }

  void _setupConnectionListener() {
    _api.connectionStatus.listen((status) {
      connectionStatus.value = status;
    });
  }

  /// 连接相机
  Future<void> connect() async {
    try {
      await _api.connect(
        searchTimeout: 8000,
        connectionTimeout: 2000,
      );
      connectionStatus.value = true;
      
      // 连接成功后立即获取曝光参数
      // await fetchExposureParams();
    } catch (e) {
      connectionStatus.value = false;
      debugPrint('Connect error: $e');
      rethrow;
    }
  }

  /// 拍照
  Future<void> takeShot() async {
    try {
      await _api.takePicture();
    } catch (e) {
      debugPrint('Take shot error: $e');
      rethrow;
    }
  }

  /// 开始实时预览
  Future<void> startLiveView() async {
    try {
      final stream = await _api.startLiveView();
      
      // 更激进的帧率限制 - 约 10 FPS
      const frameDuration = Duration(milliseconds: 100);
      
      stream.listen((frame) {
        _frameCount++;
        
        final now = DateTime.now();
        if (now.difference(_lastFrameTime) >= frameDuration) {
          _lastFrameTime = now;
          
          // 只更新 ValueNotifier，减少不必要的操作
          liveViewFrame.value = frame.data;
          
          if (_frameCount % 100 == 0) {
            debugPrint('Dart: Received frame #$_frameCount, size: ${frame.size}');
          }
        }
        // 否则跳过这一帧（帧率限制）
      }, onError: (error) {
        debugPrint('Live view error: $error');
      });
    } catch (e) {
      debugPrint('Start live view error: $e');
      rethrow;
    }
  }

  /// 停止实时预览
  Future<void> stopLiveView() async {
    await _api.stopLiveView();
    liveViewFrame.value = null;
  }

  /// 设置自拍定时器
  Future<void> setSelfTimer(int seconds) async {
    try {
      await _api.setSelfTimer(seconds);
    } catch (e) {
      debugPrint('Set self timer error: $e');
    }
  }

  /// 获取曝光参数
  Future<void> fetchExposureParams() async {
    try {
      // 并发获取所有参数
      await Future.wait([
        _fetchIso(),
        _fetchShutterSpeed(),
        _fetchAperture(),
        _fetchExposureCompensation(),
        _fetchWhiteBalance(),
        _fetchFocusMode(),
      ]);
    } catch (e) {
      debugPrint('Fetch exposure params error: $e');
    }
  }

  Future<void> _fetchIso() async {
    try {
      final iso = await _api.getIsoSpeedRate();
      isoValue.value = iso;
    } catch (e) {
      debugPrint('Fetch ISO error: $e');
    }
  }

  Future<void> _fetchShutterSpeed() async {
    try {
      final speed = await _api.getShutterSpeed();
      shutterValue.value = speed;
    } catch (e) {
      debugPrint('Fetch shutter speed error: $e');
    }
  }

  Future<void> _fetchAperture() async {
    try {
      final aperture = await _api.getFNumber();
      apertureValue.value = aperture;
    } catch (e) {
      debugPrint('Fetch aperture error: $e');
    }
  }

  Future<void> _fetchExposureCompensation() async {
    try {
      final ev = await _api.getExposureCompensation();
      debugPrint('Fetch EV: $ev');
      evValue.value = ev;
    } catch (e) {
      debugPrint('Fetch EV error: $e');
    }
  }

  Future<void> _fetchWhiteBalance() async {
    try {
      final wb = await _api.getWhiteBalance();
      wbValue.value = wb.toString();
    } catch (e) {
      debugPrint('Fetch WB error: $e');
    }
  }

  Future<void> _fetchFocusMode() async {
    try {
      final focus = await _api.getFocusMode();
      focusValue.value = focus;
    } catch (e) {
      debugPrint('Fetch focus mode error: $e');
    }
  }

  /// 获取可用 ISO
  Future<void> fetchAvailableIso() async {
    try {
      final isoList = await _api.getAvailableIsoSpeedRate();
      availableIso.value = isoList.join(', ');
    } catch (e) {
      debugPrint('Fetch available ISO error: $e');
    }
  }

  /// 设置曝光补偿
  Future<void> setExposureCompensation(double value) async {
    try {
      await _api.setExposureCompensation(value);
      await _fetchExposureCompensation();
    } catch (e) {
      debugPrint('Set EV error: $e');
      rethrow;
    }
  }

  /// 打开WiFi设置
  Future<void> openWifiSettings() async {
    try {
      await AppSettings.openAppSettingsPanel(AppSettingsPanelType.wifi);
    } catch (e) {
      debugPrint('Open WiFi settings error: $e');
      // 如果打开WiFi设置失败，尝试打开通用设置页面
      try {
        await AppSettings.openAppSettings();
      } catch (e2) {
        debugPrint('Open app settings error: $e2');
        rethrow;
      }
    }
  }

  void dispose() {
    _api.dispose();
  }
}
