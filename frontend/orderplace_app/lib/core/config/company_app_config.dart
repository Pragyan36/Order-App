class CompanyAppConfig {
  static const companyId = String.fromEnvironment('COMPANY_ID', defaultValue: '');
  static const companyCode = String.fromEnvironment('COMPANY_CODE', defaultValue: '');
  static const launchCode = String.fromEnvironment('LAUNCH_CODE', defaultValue: '');
  static const appName = String.fromEnvironment('APP_NAME', defaultValue: 'OrderPlace');

  static bool get isBranded => companyId.isNotEmpty || launchCode.isNotEmpty;

  static String get displayName =>
      isBranded && appName.isNotEmpty ? appName : 'OrderPlace';
}
