import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class QRScannerPage extends StatefulWidget {
  const QRScannerPage({super.key});

  @override
  State<QRScannerPage> createState() => _QRScannerPageState();
}

class _QRScannerPageState extends State<QRScannerPage> with SingleTickerProviderStateMixin {
  bool _isScanned = false;
  bool _torchOn = false;

  late final AnimationController _animationController;
  late final Animation<double> _animation;

  final MobileScannerController _controller = MobileScannerController();

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();

    _animation = Tween<double>(begin: 0, end: 1).animate(CurvedAnimation(parent: _animationController, curve: Curves.linear));
  }

  @override
  void dispose() {
    _animationController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _toggleTorch() {
    setState(() {
      _torchOn = !_torchOn;
      _controller.toggleTorch();
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            fit: BoxFit.cover,
            onDetect: (BarcodeCapture capture) {
              if (_isScanned) return;
              _isScanned = true;

              final barcodes = capture.barcodes;
              if (barcodes.isNotEmpty) {
                final code = barcodes.first.rawValue ?? '未知二维码';

                Navigator.pop(context, code);
              }
            },
          ),

          /// 返回
          Positioned(
            top: 40,
            left: 10,
            child: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
          ),

          /// 顶部提示
          Positioned(
            top: 50,
            left: 0,
            right: 0,
            child: Center(
              child: Text(
                '扫描二维码',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  shadows: [Shadow(blurRadius: 4, color: Colors.black54, offset: Offset(0, 1))],
                ),
              ),
            ),
          ),

          /// 扫描线
          AnimatedBuilder(
            animation: _animationController,
            builder: (context, child) {
              return Positioned(
                top: _animation.value * screenSize.height,
                left: 0,
                right: 0,
                child: Container(
                  height: 2, // 光束高度，可以调节
                  margin: const EdgeInsets.symmetric(horizontal: 40), // 控制光束宽度
                  decoration: BoxDecoration(
                    gradient: LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight, colors: [Colors.transparent, Colors.greenAccent.withAlpha((180)), Colors.greenAccent.withAlpha((255)), Colors.greenAccent.withAlpha((180)), Colors.transparent], stops: [0.0, 0.25, 0.5, 0.75, 1.0]),
                    borderRadius: BorderRadius.circular(10), // 圆角
                    boxShadow: [BoxShadow(color: Colors.greenAccent.withAlpha(100), blurRadius: 10, spreadRadius: 3)],
                  ),
                ),
              );
            },
          ),

          /// 轻触照亮按钮
          Positioned(
            top: screenSize.height * 0.7,
            left: 0,
            right: 0,
            child: Center(
              child: GestureDetector(
                onTap: _toggleTorch,
                child: Text(
                  _torchOn ? '轻触关闭' : '轻触照亮',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    shadows: [Shadow(blurRadius: 4, color: Colors.black54, offset: Offset(0, 1))],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
