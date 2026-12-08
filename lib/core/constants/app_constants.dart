class AppConstants {
  AppConstants._();

  static const String appName = 'Aqentra';
  static const String appTagline = 'Campus Peer Tutoring';

  static const int minTitleLength = 10;
  static const int maxTitleLength = 120;
  static const int minBodyLength = 20;
  static const int maxBodyLength = 2000;
  static const int maxAttachments = 3;
  static const int minPasswordLength = 8;
  static const int maxNameLength = 30;
  static const int maxBioLength = 200;
  static const int minExperienceLength = 50;
  static const int maxExperienceLength = 1000;
  static const int maxChatLength = 1500;
  static const int maxImageBytes = 5 * 1024 * 1024; // 5 MB
  static const double minWithdrawalAmount = 100.0;

  static const int xpPerQuestion = 15;
  static const int xpPerAnswer = 30;
  static const int xpPerBestAnswer = 100;
}
