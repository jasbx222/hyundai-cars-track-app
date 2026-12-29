/// A notification from Firebase. The server sends the page it is about, never personal data.
class PushMessage {
  const PushMessage({required this.title, required this.body, this.entityType, this.entityId});

  final String title;
  final String body;
  final String? entityType;
  final String? entityId;
}

/// The notifications of the phone. Hides Firebase from the rest of the app.
abstract interface class PushService {
  /// `android` or `ios`, as the server names them.
  String get platform;

  /// Asks the person for permission the first time, and registers the phone. Its address then comes in [addresses].
  /// Without permission the notifications still arrive while the app is open.
  Future<void> start();

  /// Where the server sends the notifications of this phone. Firebase changes it now and then.
  Stream<String> get addresses;

  /// Came while the app was open. The phone shows nothing by itself then.
  Stream<PushMessage> get arrived;

  /// Tapped by the person, also when that started the app.
  Stream<PushMessage> get opened;

  /// No more notifications on this phone, even when the server could not be told.
  Future<void> stop();
}

/// For builds without the Firebase keys of the company. The notifications inside the app still work.
class NoPush implements PushService {
  const NoPush();

  @override
  String get platform => 'android';
  @override
  Future<void> start() async {}
  @override
  Stream<String> get addresses => const Stream.empty();
  @override
  Stream<PushMessage> get arrived => const Stream.empty();
  @override
  Stream<PushMessage> get opened => const Stream.empty();
  @override
  Future<void> stop() async {}
}
