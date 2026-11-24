import 'dart:async';
import 'package:flutter/material.dart';
import '../services/network_service.dart';

class OfflineBannerWrapper extends StatefulWidget {
  final Widget child;
  const OfflineBannerWrapper({super.key, required this.child});

  @override
  State<OfflineBannerWrapper> createState() => _OfflineBannerWrapperState();
}

class _OfflineBannerWrapperState extends State<OfflineBannerWrapper> {
  bool _isConnected = true;
  late StreamSubscription<bool> _subscription;

  @override
  void initState() {
    super.initState();
    NetworkService.instance.initialize();
    NetworkService.instance.checkInitialConnection().then((connected) {
      if (mounted) {
        setState(() {
          _isConnected = connected;
        });
      }
    });

    _subscription =
        NetworkService.instance.onConnectionChanged.listen((connected) {
          if (mounted) {
            setState(() {
              _isConnected = connected;
            });
          }
        });
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (!_isConnected)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Material(
              color: Colors.red.shade700,
              child: SafeArea(
                bottom: false,
                child: Container(
                  padding:
                  const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                  alignment: Alignment.center,
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.wifi_off, color: Colors.white, size: 18),
                      SizedBox(width: 8),
                      Text(
                        '인터넷 연결이 끊겼습니다. 네트워크 상태를 확인해주세요.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
