import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'dart:typed_data';

class CameraService {
  static const platform = MethodChannel('com.example.remote_app/camera');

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

  CameraService() {
    _setupMethodCallHandler();
  }

  int _frameCount = 0;
  
  void _setupMethodCallHandler() {
    platform.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'onLiveViewFrame':
          _frameCount++;
          if (_frameCount % 100 == 0) {
            print('Flutter received frame #$_frameCount');
          }
          final Uint8List frameData = call.arguments;
          liveViewFrame.value = frameData;
          break;
        case 'onConnectionStatusChanged':
          connectionStatus.value = call.arguments as bool;
          break;
        case 'onIsoChanged':
          isoValue.value = call.arguments as String;
          break;
        case 'onShutterSpeedChanged':
          shutterValue.value = call.arguments as String;
          break;
        case 'onApertureChanged':
          apertureValue.value = call.arguments as String;
          break;
        case 'onEvChanged':
          evValue.value = call.arguments as String;
          break;
        case 'onWhiteBalanceChanged':
          wbValue.value = call.arguments as String;
          break;
        case 'onFocusModeChanged':
          focusValue.value = call.arguments as String;
          break;
      }
    });
  }

  Future<void> connect() async {
    try {
      await platform.invokeMethod('connect');
      connectionStatus.value = true;
    } catch (e) {
      connectionStatus.value = false;
      rethrow;
    }
  }

  Future<void> takeShot() async {
    try {
      await platform.invokeMethod('takeShot');
    } catch (e) {
      rethrow;
    }
  }

  Future<void> startLiveView() async {
    try {
      await platform.invokeMethod('startLiveView');
    } catch (e) {
      rethrow;
    }
  }

  Future<void> stopLiveView() async {
    try {
      await platform.invokeMethod('stopLiveView');
    } catch (e) {
      rethrow;
    }
  }

  Future<void> setSelfTimer(int seconds) async {
    try {
      await platform.invokeMethod('setSelfTimer', {'seconds': seconds});
    } catch (e) {
      rethrow;
    }
  }

  Future<void> fetchExposureParams() async {
    try {
      await platform.invokeMethod('fetchExposureParams');
    } catch (e) {
      rethrow;
    }
  }

  Future<void> fetchAvailableIso() async {
    try {
      final result = await platform.invokeMethod('fetchAvailableIso');
      availableIso.value = result as String;
    } catch (e) {
      rethrow;
    }
  }

  Future<void> setExposureCompensation(double value) async {
    try {
      await platform.invokeMethod('setExposureCompensation', {'value': value});
    } catch (e) {
      rethrow;
    }
  }

  Future<void> openWifiSettings() async {
    try {
      await platform.invokeMethod('openWifiSettings');
    } catch (e) {
      rethrow;
    }
  }

  void dispose() {
    stopLiveView();
  }
}

