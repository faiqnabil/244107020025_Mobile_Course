/// Konfigurasi aplikasi yang berasal dari `--dart-define`.
///
/// Nilai di sini bukan tempat menyimpan rahasia: `--dart-define` ikut
/// terkompilasi ke binary dan dapat diekstrak. API key, private key, atau
/// password tidak boleh ditambahkan ke file ini.
class AppConfig {
  const AppConfig._();

  static const String appName = 'Secure Campus Notes';

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://staging.example.ac.id',
  );

  static const bool useDemoBackend = bool.fromEnvironment(
    'USE_DEMO_BACKEND',
    defaultValue: true,
  );

  /// CA demo yang dipin untuk pengujian certificate pinning lokal.
  /// Ganti dengan CA milik backend produksi sebelum rilis nyata.
  static const String pinnedCaAsset = 'assets/certs/demo_api_ca.pem';

  /// Menolak konfigurasi URL yang tidak memakai HTTPS.
  static void validate() {
    if (!isValidHttpsUrl(apiBaseUrl)) {
      throw StateError(
        'API_BASE_URL harus berupa URL HTTPS yang valid (saat ini: $apiBaseUrl).',
      );
    }
  }

  static bool isValidHttpsUrl(String value) {
    final uri = Uri.tryParse(value);
    return uri != null &&
        uri.scheme == 'https' &&
        uri.host.isNotEmpty &&
        !uri.hasQuery &&
        !uri.hasFragment;
  }
}
