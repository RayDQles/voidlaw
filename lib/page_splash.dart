import 'package:flutter/material.dart';

import 'page_home.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  bool _logoLoaded = false;

  @override
  void initState() {
    super.initState();
    // 先初始化动画控制器，动画持续2秒
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 2));
    _animation = Tween<double>(begin: 0.0, end: 1.0).animate(_controller);

    // 监听动画结束，跳转首页
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const HomePage()));
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (!_logoLoaded) {
      // 预缓存图片，确保图片加载完毕再播放动画
      precacheImage(const AssetImage('assets/logo.png'), context).then((_) {
        if (!mounted) return;
        setState(() {
          _logoLoaded = true;
        });
        _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: _logoLoaded
            ? FadeTransition(
                opacity: _animation,
                child: Image.asset('assets/logo.png', width: 150, height: 150, fit: BoxFit.contain),
              )
            : const SizedBox.shrink(),
      ),
    );
  }
}
