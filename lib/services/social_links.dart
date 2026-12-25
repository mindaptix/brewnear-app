const _hosts = {
  'li': 'linkedin.com',
  'ig': 'instagram.com',
  'yt': 'youtube.com',
  'fb': 'facebook.com',
};

/// Turns a username or profile link into a link on that network.
/// Links to any other site are refused, because other people type these.
Uri? socialUri(String network, String? value) {
  final host = _hosts[network];
  var text = value?.trim() ?? '';
  if (host == null || text.isEmpty) return null;
  if (text.contains('/') || text.contains('.com')) {
    if (!text.contains('://')) text = 'https://$text';
    final uri = Uri.tryParse(text);
    if (uri == null || !{'http', 'https'}.contains(uri.scheme)) return null;
    if (uri.host != host && !uri.host.endsWith('.$host')) return null;
    return uri.replace(scheme: 'https');
  }
  final handle = Uri.encodeComponent(text.replaceFirst(RegExp('^@'), ''));
  if (handle.isEmpty) return null;
  return Uri.parse(switch (network) {
    'li' => 'https://www.linkedin.com/in/$handle',
    'yt' => 'https://www.youtube.com/@$handle',
    _ => 'https://www.$host/$handle',
  });
}
