import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SwitchScanState {
  final bool isScanning;
  final int currentIndex;
  final int totalItems;
  final int speedMs;

  SwitchScanState({
    this.isScanning = false,
    this.currentIndex = 0,
    this.totalItems = 0,
    this.speedMs = 1500,
  });

  SwitchScanState copyWith({
    bool? isScanning,
    int? currentIndex,
    int? totalItems,
    int? speedMs,
  }) {
    return SwitchScanState(
      isScanning: isScanning ?? this.isScanning,
      currentIndex: currentIndex ?? this.currentIndex,
      totalItems: totalItems ?? this.totalItems,
      speedMs: speedMs ?? this.speedMs,
    );
  }
}

class SwitchScanningNotifier extends Notifier<SwitchScanState> {
  Timer? _timer;

  @override
  SwitchScanState build() {
    ref.onDispose(() {
      _timer?.cancel();
    });
    return SwitchScanState();
  }

  void configure({required int totalItems, int speedMs = 1500}) {
    state = state.copyWith(totalItems: totalItems, speedMs: speedMs, currentIndex: 0);
  }

  void startScanning() {
    if (state.totalItems == 0) return;
    _timer?.cancel();
    state = state.copyWith(isScanning: true);
    _timer = Timer.periodic(Duration(milliseconds: state.speedMs), (_) {
      final next = (state.currentIndex + 1) % state.totalItems;
      state = state.copyWith(currentIndex: next);
    });
  }

  void stopScanning() {
    _timer?.cancel();
    _timer = null;
    state = state.copyWith(isScanning: false);
  }

  void setSpeed(int speedMs) {
    state = state.copyWith(speedMs: speedMs);
    if (state.isScanning) {
      startScanning();
    }
  }

  int selectCurrent() {
    return state.currentIndex;
  }
}

final switchScanningProvider = NotifierProvider<SwitchScanningNotifier, SwitchScanState>(SwitchScanningNotifier.new);
