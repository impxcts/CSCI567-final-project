import 'package:url_launcher/url_launcher.dart';

/// Links into Google Maps. These use Google's public "Maps URLs", which need
/// no API key. On a phone they open the Google Maps app if it's installed,
/// otherwise the browser. On a computer they open a new browser tab.
class GoogleMapsLinks {
  /// A pin at the exact coordinates.
  static Uri place(double latitude, double longitude) => Uri.https(
        'www.google.com',
        '/maps/search/',
        {'api': '1', 'query': '$latitude,$longitude'},
      );

  /// Walking directions from wherever the person is to the coordinates.
  static Uri walkingDirections(double latitude, double longitude) => Uri.https(
        'www.google.com',
        '/maps/dir/',
        {
          'api': '1',
          'destination': '$latitude,$longitude',
          'travelmode': 'walking',
        },
      );

  /// Opens a link outside the app. Returns false if nothing could open it.
  static Future<bool> open(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
