import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/services/pmb_api.dart';

void main() {
  test('requires a reachable API URL', () async {
    final api = LaravelPmbApi(baseUrl: '');

    await expectLater(
      api.authenticate(email: 'user@example.com', password: 'password'),
      throwsA(
        isA<PmbApiException>().having(
          (error) => error.message,
          'message',
          contains('PMB_API_URL'),
        ),
      ),
    );
  });
}
