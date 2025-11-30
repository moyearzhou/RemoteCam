import 'package:flutter/material.dart';
import 'dart:typed_data';
import '../services/camera_service.dart';

class LiveViewWidget extends StatefulWidget {
  final CameraService cameraService;

  const LiveViewWidget({
    super.key,
    required this.cameraService,
  });

  @override
  State<LiveViewWidget> createState() => _LiveViewWidgetState();
}

class _LiveViewWidgetState extends State<LiveViewWidget> {
  Uint8List? _currentFrame;
  int _frameCount = 0;
  
  @override
  void initState() {
    super.initState();
    widget.cameraService.liveViewFrame.addListener(_onFrameChanged);
  }
  
  @override
  void dispose() {
    widget.cameraService.liveViewFrame.removeListener(_onFrameChanged);
    super.dispose();
  }
  
  void _onFrameChanged() {
    final newFrame = widget.cameraService.liveViewFrame.value;
    if (newFrame != null && mounted) {
      setState(() {
        _currentFrame = newFrame;
        _frameCount++;
      });
      
      if (_frameCount % 100 == 0) {
        debugPrint('Flutter displaying frame #$_frameCount');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_currentFrame == null) {
      return Container(
        color: Colors.black,
        child: const Center(
          child: Text(
            '等待实时画面...',
            style: TextStyle(color: Colors.white54),
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
      height: double.infinity,
      color: Colors.black,
      child: Image.memory(
        _currentFrame!,
        fit: BoxFit.contain,
        gaplessPlayback: true,
        // 使用固定的 key 避免 widget 重建
        filterQuality: FilterQuality.low, // 使用低质量过滤，提高性能
      ),
    );
  }
}
