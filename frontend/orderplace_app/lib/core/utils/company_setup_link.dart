import '../router/app_router.dart';

/// Builds paths and shareable URLs for client company onboarding.
class CompanySetupLink {
  CompanySetupLink._();

  static String path({String? launchCode}) {
    if (launchCode == null || launchCode.trim().isEmpty) {
      return AppRoutes.companySetup;
    }
    return '${AppRoutes.companySetup}?code=${Uri.encodeComponent(launchCode.trim())}';
  }

  static String shareUrl({String? launchCode}) {
    final base = Uri.base;
    final setupPath = path(launchCode: launchCode);
    if (base.scheme == 'http' || base.scheme == 'https') {
      return '${base.origin}$setupPath';
    }
    return setupPath;
  }

  static String inviteMessage({
    required String companyName,
    required String launchCode,
  }) {
    final url = shareUrl(launchCode: launchCode);
    return '''
Welcome to OrderPlace!

$companyName — use this link to create your company admin account and order app:

$url

Your launch code: $launchCode

Steps:
1. Open the link above
2. Enter your company and admin details
3. Sign in and start managing your restaurant
'''
        .trim();
  }
}
