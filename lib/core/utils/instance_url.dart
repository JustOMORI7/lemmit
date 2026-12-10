/// Normalizes and validates a Lemmy instance address.
///
/// Only HTTPS instances are accepted so credentials and session tokens are
/// never sent over cleartext connections. Users may enter either
/// `lemmy.world` or `https://lemmy.world`.
class InstanceUrl {
  const InstanceUrl._();

  static final RegExp _hostname = RegExp(
    r'^(?=.{1,253}$)([a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?\.)+[a-zA-Z]{2,63}$',
  );

  static String normalize(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      throw const FormatException(l.urlErrEmpty);
    }
    if (trimmed.contains(RegExp(r'\s'))) {
      throw const FormatException(l.urlErrSpaces);
    }

    final withScheme = trimmed.contains('://') ? trimmed : 'https://$trimmed';
    final uri = Uri.tryParse(withScheme);
    if (uri == null || uri.host.isEmpty) {
      throw const FormatException(l.urlErrInvalid);
    }
    if (uri.scheme != 'https') {
      throw const FormatException(
        l.urlErrHttpsOnly,
      );
    }
    if (uri.userInfo.isNotEmpty) {
      throw const FormatException(l.urlErrCredentials);
    }
    if (uri.hasQuery || uri.hasFragment) {
      throw const FormatException(
        l.urlErrPathQuery,
      );
    }
    if (uri.path.isNotEmpty && uri.path != '/') {
      throw const FormatException(
        l.urlErrPath,
      );
    }

    final host = uri.host.toLowerCase();
    if (host != 'localhost' && !_hostname.hasMatch(host)) {
      throw const FormatException(l.urlErrDomain);
    }

    return 'https://$host';
  }

  static String? tryNormalize(String input) {
    try {
      return normalize(input);
    } on FormatException {
      return null;
    }
  }

  static String hostOf(String instanceUrl) {
    final uri = Uri.tryParse(instanceUrl);
    return uri?.host ?? instanceUrl;
  }
}
