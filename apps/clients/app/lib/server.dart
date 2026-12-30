/// Where Fitadel is, given when the app is built:
/// `--dart-define=FITADEL_URL=https://…`. Without it, the local stack.
final Uri serverUrl = readServerUrl(
  const String.fromEnvironment(
    'FITADEL_URL',
    defaultValue: 'http://localhost:8080',
  ),
);

/// Refuses an address that tokens would travel to unencrypted. `localhost` may
/// do without: nothing sent there leaves the device.
Uri readServerUrl(String address) {
  final url = Uri.parse(address);
  final isLocal = url.isScheme('http') && url.host == 'localhost';
  if (isLocal || (url.isScheme('https') && url.host.isNotEmpty)) return url;
  throw ArgumentError.value(address, 'FITADEL_URL', 'has to be https');
}
