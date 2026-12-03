import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Future<T> withMockClient<T>(
  MockClient client,
  Future<T> Function() callback,
) {
  return http.runWithClient(callback, () => client);
}
