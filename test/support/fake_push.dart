import 'dart:async';

import 'package:hyundai_track/core/device/push/push_service.dart';

/// A phone whose notifications the test sends by hand.
class FakePush implements PushService {
  FakePush({this.address = 'phone-1', this.startedBy});

  /// What Firebase gives the phone when it registers. Null: the phone cannot get notifications.
  final String? address;

  /// The notification whose tap started the app.
  final PushMessage? startedBy;

  final _addresses = StreamController<String>.broadcast();
  final messages = StreamController<PushMessage>.broadcast();
  final taps = StreamController<PushMessage>.broadcast();
  final calls = <String>[];

  void moveTo(String address) => _addresses.add(address);

  @override
  String get platform => 'android';
  @override
  Stream<String> get addresses => _addresses.stream;
  @override
  Stream<PushMessage> get arrived => messages.stream;
  @override
  Stream<PushMessage> get opened async* {
    if (startedBy case final first?) yield first;
    yield* taps.stream;
  }

  @override
  Future<void> start() async {
    calls.add('start');
    if (address case final address?) _addresses.add(address);
  }

  @override
  Future<void> stop() async => calls.add('stop');
}
