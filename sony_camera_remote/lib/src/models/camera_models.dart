import 'dart:typed_data';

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
  final String mode;
  final int colorTemperature;

  WhiteBalance(this.mode, this.colorTemperature);

  @override
  String toString() {
    if (colorTemperature > 0) {
      return '$colorTemperature K';
    }
    return mode;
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

