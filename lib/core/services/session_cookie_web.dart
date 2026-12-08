import 'package:web/web.dart' as web;

void writeCookie(String name, String value, int maxAgeSeconds) {
  final encoded = Uri.encodeComponent(value);
  web.document.cookie =
      '$name=$encoded; path=/; max-age=$maxAgeSeconds; SameSite=Lax';
}

String? readCookie(String name) {
  final cookies = web.document.cookie.split(';');
  final prefix = '$name=';
  for (final rawCookie in cookies) {
    final trimmed = rawCookie.trim();
    if (trimmed.startsWith(prefix)) {
      return Uri.decodeComponent(trimmed.substring(prefix.length));
    }
  }
  return null;
}

void deleteCookie(String name) {
  web.document.cookie = '$name=; path=/; max-age=0; SameSite=Lax';
}
