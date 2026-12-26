import 'package:url_launcher/url_launcher.dart';

import 'api_client.dart';

/// The public pages that the app stores also link to.
enum LegalPage {
  terms('Terms of Use', '/terms'),
  privacy('Privacy Policy', '/privacy'),
  childSafety('Child safety standards', '/child-safety');

  final String title;
  final String path;
  const LegalPage(this.title, this.path);

  Future<void> open() => launchUrl(
    Uri.parse('${ApiClient.baseUrl}$path'),
    mode: LaunchMode.externalApplication,
  );
}
