/// Validation, normalization and matching of manifest `netHosts` patterns
/// (pure Dart, shared by manifest parsing, the host network gate and the
/// consent dialog so that every layer agrees on what a pattern means).
///
/// A pattern is either an exact host name (`api.example.com`) or a wildcard
/// (`*.example.com`) that matches every subdomain of the suffix at any depth,
/// but never the suffix itself.
///
/// Accepted patterns are canonical:
/// - lowercase ASCII only (internationalized names must be written in
///   punycode, `xn--...`); uppercase is rejected rather than folded so that the
///   manifest, the catalog and the consent dialog always show the same text;
/// - no scheme, port, path, user info, query, whitespace or trailing dot;
/// - every label is 1-63 characters of `[a-z0-9-]`, not starting or ending
///   with `-`; the whole name is at most 253 characters;
/// - the last label contains a letter, which rules out IP literals (network
///   access is reasoned about by name; the host additionally blocks private
///   addresses after DNS resolution);
/// - at least two labels, and the name is not a public suffix;
/// - `*` may only appear as the entire first label, and the suffix after
///   `*.` must itself have at least two labels and must not be a public
///   suffix from [publicSuffixes] (so `*.com`, `*.com.cn` and `*.github.io`
///   are rejected).
abstract final class NetHostPattern {
  static const int _maxNameLength = 253;
  static const int _maxLabelLength = 63;

  /// Built-in list of registry and multi-tenant suffixes under which
  /// unrelated parties own sibling names. Single-label top-level domains are
  /// already covered by the two-label minimum and are not listed.
  static const Set<String> publicSuffixes = {
    // Second-level registry suffixes.
    'com.cn', 'net.cn', 'org.cn', 'gov.cn', 'edu.cn', 'ac.cn',
    'com.hk', 'net.hk', 'org.hk', 'edu.hk',
    'com.tw', 'net.tw', 'org.tw', 'idv.tw', 'edu.tw',
    'com.mo', 'net.mo', 'org.mo',
    'co.uk', 'org.uk', 'me.uk', 'ac.uk', 'gov.uk', 'ltd.uk', 'plc.uk',
    'co.jp', 'ne.jp', 'or.jp', 'ac.jp', 'go.jp', 'ad.jp', 'gr.jp',
    'co.kr', 'or.kr', 'ne.kr', 'ac.kr', 'go.kr',
    'com.au', 'net.au', 'org.au', 'edu.au', 'gov.au', 'id.au',
    'co.nz', 'net.nz', 'org.nz',
    'com.sg', 'net.sg', 'org.sg', 'edu.sg',
    'com.my', 'net.my', 'org.my',
    'co.id', 'or.id', 'web.id',
    'co.th', 'in.th', 'or.th',
    'com.vn', 'net.vn',
    'com.ph', 'net.ph',
    'co.in', 'net.in', 'org.in', 'firm.in', 'gen.in', 'ind.in',
    'co.za', 'org.za',
    'com.br', 'net.br', 'org.br',
    'com.mx', 'org.mx',
    'com.ar', 'com.co', 'com.tr', 'com.ua', 'com.ru', 'com.pl',
    'co.il', 'org.il',
    // Multi-tenant hosting and dynamic DNS suffixes.
    'github.io', 'gitlab.io', 'githubusercontent.com',
    'pages.dev', 'workers.dev', 'r2.dev', 'trycloudflare.com',
    'vercel.app', 'netlify.app', 'web.app', 'firebaseapp.com',
    'herokuapp.com', 'appspot.com', 'blogspot.com',
    'cloudfront.net', 'azurewebsites.net', 'azureedge.net',
    's3.amazonaws.com', 'amazonaws.com',
    'glitch.me', 'repl.co', 'fly.dev', 'onrender.com',
    'ngrok.io', 'ngrok-free.app', 'ngrok.app',
    'duckdns.org', 'no-ip.org', 'ddns.net',
  };

  static final RegExp _label = RegExp(r'^[a-z0-9](?:[a-z0-9-]*[a-z0-9])?$');
  static final RegExp _hasLetter = RegExp('[a-z]');

  /// Whether [pattern] is a wildcard (`*.example.com`) pattern.
  static bool isWildcard(String pattern) => pattern.startsWith('*.');

  /// Returns why [pattern] is not an acceptable `netHosts` entry, or `null`
  /// when it is valid.
  static String? validate(String pattern) {
    if (pattern.isEmpty) return '主机名为空';
    if (pattern.contains(RegExp(r'\s'))) return '主机名不能包含空白字符';
    if (pattern != pattern.toLowerCase()) return '主机名必须全部小写';
    if (pattern.contains('://')) return '只能写主机名，不能带协议';
    for (final forbidden in const ['/', ':', '@', '?', '#', '[', ']']) {
      if (pattern.contains(forbidden)) {
        return '只能写主机名，不能带端口、路径或其他部分（含有 "$forbidden"）';
      }
    }
    if (pattern.endsWith('.')) return '主机名不能以点结尾';

    final wildcard = isWildcard(pattern);
    final name = wildcard ? pattern.substring(2) : pattern;
    if (name.contains('*')) return '通配符只能作为第一段，写成 "*.example.com"';
    if (name.length > _maxNameLength) return '主机名过长';

    final labels = name.split('.');
    for (final label in labels) {
      if (label.isEmpty) return '主机名含有空段';
      if (label.length > _maxLabelLength) return '主机名的某一段过长';
      if (!_label.hasMatch(label)) return '主机名的某一段含有非法字符: "$label"';
    }
    if (!_hasLetter.hasMatch(labels.last)) return '不能使用 IP 地址，只能使用域名';
    if (labels.length < 2) {
      return wildcard ? '通配符后至少需要两段域名，例如 "*.example.com"' : '主机名至少需要两段';
    }
    if (publicSuffixes.contains(name)) {
      return wildcard ? '不能对公共后缀 "$name" 使用通配符' : '不能直接使用公共后缀 "$name"';
    }
    return null;
  }

  /// Whether [pattern] is a valid `netHosts` entry.
  static bool isValid(String pattern) => validate(pattern) == null;

  /// Normalizes a request host for matching: trims, lowercases and strips a
  /// single trailing dot (`Example.COM.` becomes `example.com`).
  static String normalizeHost(String host) {
    var h = host.trim().toLowerCase();
    if (h.endsWith('.')) h = h.substring(0, h.length - 1);
    return h;
  }

  /// Whether [host] matches [pattern]. [host] is normalized first; an
  /// invalid [pattern] never matches.
  static bool matches(String pattern, String host) {
    if (!isValid(pattern)) return false;
    final h = normalizeHost(host);
    if (h.isEmpty || h.split('.').contains('')) return false;
    if (isWildcard(pattern)) {
      final suffix = pattern.substring(1); // '.example.com'
      return h.length > suffix.length && h.endsWith(suffix);
    }
    return h == pattern;
  }

  /// Whether [host] matches any of [patterns].
  static bool matchesAny(Iterable<String> patterns, String host) {
    for (final pattern in patterns) {
      if (matches(pattern, host)) return true;
    }
    return false;
  }
}
