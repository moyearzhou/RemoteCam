import 'dart:typed_data';

import 'package:sony_camera_remote/utils/my_logger.dart';

/// 相机帧数据
class CameraFrame {
  final Uint8List data;
  final int size;
  final int seqNumber;
  final int timestamp;

  CameraFrame({
    required this.data,
    required this.size,
    required this.seqNumber,
    required this.timestamp,
  });
}

/// 相机参数
class CameraParameter<T> {
  final T current;
  final List<T> available;
  final bool supported;

  CameraParameter({
    required this.current,
    this.available = const [],
    this.supported = true,
  });
}

/// ISO 参数
typedef IsoParameter = CameraParameter<String>;

/// 快门速度参数
typedef ShutterSpeedParameter = CameraParameter<String>;

/// 光圈参数
typedef ApertureParameter = CameraParameter<String>;

/// 曝光补偿参数
typedef ExposureCompensationParameter = CameraParameter<int>;

/// 白平衡
class WhiteBalance {
  final String? whiteBalanceMode;
  final int? colorTemperature;

  final List<int>? colorTemperatureRange;

  WhiteBalance({this.whiteBalanceMode, this.colorTemperature,this.colorTemperatureRange});

  @override
  String toString() {
    return 'WhiteBalance{colorTemperature: $colorTemperature, whiteBalanceMode: $whiteBalanceMode, colorTemperatureRange: $colorTemperatureRange}';
  }

  factory WhiteBalance.fromJson(dynamic json) {
    if (json == null) {
      return WhiteBalance();
    }

    // debugLog("whiteBalanceJson: $json");

    var colorTemperature = -1;
    var whiteBalanceMode = "Unknown";
    var colorTemperatureRange = <int>[];

    try {
      colorTemperature = json['colorTemperature'] ?? -1;
      whiteBalanceMode = json['whiteBalanceMode'];
      var range = json['colorTemperatureRange'] ?? [];

      if (range is List && range.length > 1) {
        for (var i = 0; i < range.length; i++) {
          final value = range[i];
          if (value is String) {
             final convertedValue = int.tryParse(value);
             if (convertedValue != null) {
               colorTemperatureRange.add(convertedValue);
             }
          } else if (value is int) {
            colorTemperatureRange.add(value);
          }
        }
      }
    } catch (e) {
      debugLog("WhiteBalance.fromJson error: $e");
      // rethrow;
    }

    return WhiteBalance(
      colorTemperature: colorTemperature,
      whiteBalanceMode: whiteBalanceMode,
      colorTemperatureRange: colorTemperatureRange,
    );
  }
}

/// 对焦模式
enum FocusMode {
  manual('MF'),
  auto('AF'),
  continuous('AF-C'),
  unknown('Unknown');

  final String value;
  const FocusMode(this.value);

  static FocusMode fromString(String value) {
    return FocusMode.values.firstWhere(
      (e) => e.value == value,
      orElse: () => FocusMode.unknown,
    );
  }
}

/// 相机状态
enum CameraStatus {
  idle,
  stillCapturing,
  movieRecording,
  unknown;

  static CameraStatus fromString(String value) {
    switch (value.toLowerCase()) {
      case 'idle':
        return CameraStatus.idle;
      case 'stillcapturing':
        return CameraStatus.stillCapturing;
      case 'movierecording':
        return CameraStatus.movieRecording;
      default:
        return CameraStatus.unknown;
    }
  }
}

/// 相机事件
class CameraEvent {
  final CameraStatus? status;
  final IsoParameter? iso;
  final ShutterSpeedParameter? shutterSpeed;
  final ApertureParameter? aperture;
  final ExposureCompensationParameter? exposureCompensation;
  final WhiteBalance? whiteBalance;
  final FocusMode? focusMode;

  CameraEvent({
    this.status,
    this.iso,
    this.shutterSpeed,
    this.aperture,
    this.exposureCompensation,
    this.whiteBalance,
    this.focusMode,
  });
}

