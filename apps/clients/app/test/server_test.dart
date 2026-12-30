import 'package:fitadel/server.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('is the local stack unless the build says otherwise', () {
    expect('$serverUrl', 'http://localhost:8080');
  });

  for (final address in ['https://fitadel.example', 'http://localhost:8080']) {
    test('may be $address', () {
      expect('${readServerUrl(address)}', address);
    });
  }

  for (final address in [
    'http://fitadel.example',
    'http://192.168.0.10:8080',
    // Both lead to fitadel.example
    'http://localhost.fitadel.example',
    'http://localhost@fitadel.example',
    'fitadel.example',
    'https://',
    '',
  ]) {
    test('may not be "$address"', () {
      expect(() => readServerUrl(address), throwsArgumentError);
    });
  }
}
