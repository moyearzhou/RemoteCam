import 'package:flutter/material.dart';

class CameraControlsWidget extends StatelessWidget {
  final bool shotEnabled;
  final VoidCallback onShot;
  final Function(int) onSelfTimerChanged;
  final Function(bool)? onOpenCamGallery;

  const CameraControlsWidget({
    super.key,
    required this.shotEnabled,
    required this.onShot,
    required this.onSelfTimerChanged,
    required this.onOpenCamGallery,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // 左侧按钮（灰色）
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.grey.withOpacity(0.3),
            ),
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              child: InkWell(
                  onTap: () {
                    _openCameraGallery(context);
                  },
              ),
            ),
          ),
          const SizedBox(width: 80),
          
          // 拍摄按钮（白色）
          GestureDetector(
            onTap: shotEnabled ? onShot : null,
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: shotEnabled 
                    ? Colors.white 
                    : Colors.white.withOpacity(0.3),
                boxShadow: shotEnabled ? [
                  BoxShadow(
                    color: Colors.white.withOpacity(0.3),
                    blurRadius: 16,
                    spreadRadius: 2,
                  ),
                ] : null,
              ),
            ),
          ),

          const SizedBox(width: 80),

          // 右侧占位符
          const SizedBox(width: 56),
        ],
      ),
    );
  }

  void _openCameraGallery(BuildContext context) {
    onOpenCamGallery?.call(true);
  }
}

