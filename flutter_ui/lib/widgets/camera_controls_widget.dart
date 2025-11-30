import 'package:flutter/material.dart';

class CameraControlsWidget extends StatelessWidget {
  final bool shotEnabled;
  final VoidCallback onShot;
  final Function(int) onSelfTimerChanged;

  const CameraControlsWidget({
    super.key,
    required this.shotEnabled,
    required this.onShot,
    required this.onSelfTimerChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // 占位符（左侧）
          const SizedBox(width: 48),
          const Spacer(),
          
          // 拍摄按钮
          GestureDetector(
            onTap: shotEnabled ? onShot : null,
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white,
                  width: 4,
                ),
                color: shotEnabled ? Colors.white24 : Colors.grey.withOpacity(0.3),
              ),
              child: Center(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: shotEnabled ? Colors.white : Colors.grey,
                  ),
                ),
              ),
            ),
          ),

          const Spacer(),

          // 占位符（右侧）- 可以放自拍定时器
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}

