/// Supplies this device's push token. The FCM implementation is added when
/// the Firebase project config arrives; until then [NoPushTokenProvider]
/// reports none and nothing is registered.
abstract interface class PushTokenProvider {
  Future<String?> currentToken();
}

class NoPushTokenProvider implements PushTokenProvider {
  const NoPushTokenProvider();

  @override
  Future<String?> currentToken() async => null;
}

/// Registers and removes the device token with the backend (`/devices`).
abstract interface class DeviceRegistrar {
  Future<void> register(String token);
  Future<void> unregister(String token);
}
