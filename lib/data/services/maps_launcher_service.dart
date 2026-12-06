import 'package:url_launcher/url_launcher.dart';

/// Opens links outside the app (the Google Maps app, or a browser tab).
class MapsLauncherService {
  /// Returns false if nothing could open the link.
  Future<bool> open(Uri uri) =>
      launchUrl(uri, mode: LaunchMode.externalApplication);
}
