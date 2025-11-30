import 'package:flutter/material.dart';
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
  int _frameCount = 0;
  
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: widget.cameraService.liveViewFrame,
      builder: (context, frameData, child) {
        if (frameData == null) {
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

        _frameCount++;
        if (_frameCount % 100 == 0) {
          print('Flutter displaying frame #$_frameCount');
        }

        return Container(
          width: double.infinity,
          height: double.infinity,
          color: Colors.black,
          child: Image.memory(
            frameData,
            fit: BoxFit.contain,
            gaplessPlayback: true,
            key: ValueKey(frameData.hashCode), // 强制更新
          ),
        );
      },
    );
  }
}
