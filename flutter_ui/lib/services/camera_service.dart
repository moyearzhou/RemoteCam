import 'package:flutter/foundation.dart';
import 'package:sony_camera_remote/sony_camera_remote.dart';
import 'package:app_settings/app_settings.dart';
import 'package:sony_camera_remote/utils/my_logger.dart';

/// 相机服务 - 使用纯 Dart 实现
class CameraService {
  final _api = CameraRemoteApi();
  
  // 暴露 API 供外部使用
  CameraRemoteApi get api => _api;
  
  final ValueNotifier<bool> connectionStatus = ValueNotifier<bool>(false);
  final ValueNotifier<Uint8List?> liveViewFrame = ValueNotifier<Uint8List?>(null);
  
  // 曝光参数
  final ValueNotifier<String> isoValue = ValueNotifier<String>('-');
  final ValueNotifier<String> shutterValue = ValueNotifier<String>('-');
  final ValueNotifier<String> apertureValue = ValueNotifier<String>('-');
  final ValueNotifier<String> evValue = ValueNotifier<String>('-');
  final ValueNotifier<String> wbValue = ValueNotifier<String>('-');
  final ValueNotifier<String> focusValue = ValueNotifier<String>('-');

  final ValueNotifier<List<String>> availableIso = ValueNotifier([]);
  final ValueNotifier<List<String>> availableEVs = ValueNotifier([]);
  final ValueNotifier<List<String>> availableApertures = ValueNotifier([]);
  final ValueNotifier<List<String>> availableShutterSpeeds = ValueNotifier([]);
  final ValueNotifier<List<WhiteBalance>> availableWhiteBalances = ValueNotifier([]);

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

        // 获取所有可用的曝光参数
        fetchAvailableIso(),
        fetchAvailableExposureCompensation(),
        fetchAvailableApertures(),
        fetchAvailableShutterSpeed(),
        fetchAvailableWhiteBalance(),
        // fetchAvailableFocusMode(),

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

  /// 获取可用的快门速度
  Future<void> fetchAvailableShutterSpeed() async {
    try {
      final shutterSpeed = await _api.getAvailableShutterSpeed();
      availableShutterSpeeds.value = shutterSpeed;
      debugLog('fetchAvailableShutterSpeed: $shutterSpeed');
    } catch (e) {
      debugPrint('fetchAvailableShutterSpeed error: $e');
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

  /// 获取可用光圈
  Future<void> fetchAvailableApertures() async {
    try {
      final fList = await _api.getAvailableFNumber();
      availableApertures.value = fList;
      debugLog('fetchAvailableApertures: $fList');
    } catch (e) {
      debugPrint('fetchAvailableApertures error: $e');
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

  /// 获取曝光补偿
  Future<void> _fetchExposureCompensation() async {
    try {
      final ev = await _api.getExposureCompensation();
      evValue.value = ev;
      debugLog('fetchExposureCompensation: $ev');
    } catch (e) {
      debugPrint('fetchExposureCompensation error: $e');
    }
  }

  /// 获取所有可用曝光补偿
  /// 注意：这里获取的 EV格式类似：-2, 15, -15, 1
  /// 这里详细参考SonyCameraRemote说明
  Future<void> fetchAvailableExposureCompensation() async {
    try {
      final evs = await _api.getAvailableExposureCompensation();
      debugLog('fetchAvailableExposureCompensation: $evs');
      availableEVs.value = evs;
    } catch (e) {
      debugLog('fetchAvailableExposureCompensation error: $e');
    }
  }

  /// 获取所有可用白平衡
  /// [{colorTemperature: -1, whiteBalanceMode: Auto WB}, [{colorTemperatureRange: [], whiteBalanceMode: Auto WB}, {colorTemperatureRange: [], whiteBalanceMode: Daylight}, {colorTemperatureRange: [], whiteBalanceMode: Shade}, {colorTemperatureRange: [], whiteBalanceMode: Cloudy}, {colorTemperatureRange: [], whiteBalanceMode: Incandescent}, {colorTemperatureRange: [], whiteBalanceMode: Fluorescent: Warm White (-1)}, {colorTemperatureRange: [], whiteBalanceMode: Fluorescent: Cool White (0)}, {colorTemperatureRange: [], whiteBalanceMode: Fluorescent: Day White (+1)}, {colorTemperatureRange: [], whiteBalanceMode: Fluorescent: Daylight (+2)}, {colorTemperatureRange: [], whiteBalanceMode: Flash}, {colorTemperatureRange: [], whiteBalanceMode: Underwater Auto}, {colorTemperatureRange: [9900, 2500, 100], whiteBalanceMode: Color Temperature}, {colorTemperatureRange: [], whiteBalanceMode: Custom 1}, {colorTemperatureRange: [], whiteBalanceMode: Custom 2}]
  Future<void> fetchAvailableWhiteBalance() async {
    try {
      final whiteBalance = await _api.getAvailableWhiteBalance();
      debugLog('fetchAvailableWhiteBalance: $whiteBalance');
      availableWhiteBalances.value = whiteBalance;
    } catch (e) {
      debugLog('fetchAvailableWhiteBalance error: $e');
    }
  }

  /// 获取白平衡
  Future<void> _fetchWhiteBalance() async {
    try {
      final wb = await _api.getWhiteBalance();
      wbValue.value = wb.whiteBalanceMode ?? "";
      debugLog('fetchWhiteBalance: $wb');
    } catch (e) {
      debugPrint('fetchWhiteBalance error: $e');
    }
  }

  Future<void> _fetchFocusMode() async {
    try {
      final focus = await _api.getFocusMode();
      focusValue.value = focus;
      debugLog('fetchFocusMode: $focus');
    } catch (e) {
      debugPrint('fetchFocusMode error: $e');
    }
  }

  /// 获取可用 ISO
  Future<void> fetchAvailableIso() async {
    try {
      final isoList = await _api.getAvailableIsoSpeedRate();
      availableIso.value = isoList;
      debugLog('fetchAvailableIso: $isoList');
    } catch (e) {
      debugPrint('fetchAvailableIso error: $e');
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
