import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/config/supabase_config.dart';
import 'core/services/supabase_service.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/network_status_widgets.dart';
import 'core/widgets/spotlight_search_modal.dart';
import 'features/admin/admin_screen.dart';
import 'features/auth/email_confirm_screen.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/register_screen.dart';
import 'features/chat/messages_inbox_screen.dart';
import 'features/chat/tutoring_chat_screen.dart';
import 'features/notifications/notifications_screen.dart';
import 'features/profile/edit_profile_screen.dart';
import 'features/profile/own_profile_screen.dart';
import 'features/tutor_verification/verify_tutor_screen.dart';
import 'features/feed/feed_screen.dart';
import 'features/home/home_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/profile/public_profile_screen.dart';
import 'features/questions/ask_question_screen.dart';
import 'features/questions/my_questions_screen.dart';
import 'features/questions/question_detail_screen.dart';
import 'features/setup/academic_setup_screen.dart';
import 'features/splash/splash_screen.dart';
import 'features/tutoring/tutoring_directory_screen.dart';
import 'state/app_state.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseService.initialize();
  runApp(const AqentraApp());
}

class _SpotlightIntent extends Intent {
  const _SpotlightIntent();
}

class AqentraApp extends StatefulWidget {
  final AppState? appState;

  const AqentraApp({super.key, this.appState});

  @override
  State<AqentraApp> createState() => _AqentraAppState();
}

class _AqentraAppState extends State<AqentraApp> {
  late final AppState _state;
  late final ValueNotifier<ThemeMode> _themeMode;
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    _state = widget.appState ??
        AppState(loadInitialSeed: !SupabaseConfig.isConfigured);
    _themeMode = ValueNotifier<ThemeMode>(
      _state.isDarkMode ? ThemeMode.dark : ThemeMode.light,
    );
    _state.addListener(_syncThemeMode);
  }

  void _syncThemeMode() {
    final next = _state.isDarkMode ? ThemeMode.dark : ThemeMode.light;
    if (_themeMode.value != next) {
      _themeMode.value = next;
    }
  }

  @override
  void dispose() {
    _state.removeListener(_syncThemeMode);
    _themeMode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AqentraScope(
      notifier: _state,
      child: ValueListenableBuilder<ThemeMode>(
        valueListenable: _themeMode,
        builder: (context, themeMode, _) => MaterialApp(
          title: 'Aqentra',
          debugShowCheckedModeBanner: false,
          navigatorKey: _navigatorKey,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          builder: (context, child) {
            return Shortcuts(
              shortcuts: <LogicalKeySet, Intent>{
                LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.keyK): const _SpotlightIntent(),
                LogicalKeySet(LogicalKeyboardKey.meta, LogicalKeyboardKey.keyK): const _SpotlightIntent(),
              },
              child: Actions(
                actions: <Type, Action<Intent>>{
                  _SpotlightIntent: CallbackAction<_SpotlightIntent>(
                    onInvoke: (intent) {
                      final navContext = _navigatorKey.currentContext;
                      if (navContext != null) {
                        SpotlightSearchModal.show(navContext);
                      }
                      return null;
                    },
                  ),
                },
                child: AqentraConnectivityShell(
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
            );
          },
          initialRoute: '/',
        routes: {
          '/': (context) => const SplashScreen(),
          '/onboarding': (context) => const OnboardingScreen(),
          '/login': (context) => const LoginScreen(),
          '/register': (context) => const RegisterScreen(),
          '/confirm-email': (context) => const EmailConfirmScreen(),
          '/setup': (context) => const AcademicSetupScreen(),
          '/home': (context) => const HomeScreen(),
          '/feed': (context) => const FeedScreen(),
          '/ask': (context) => const AskQuestionScreen(),
          '/my-questions': (context) => const MyQuestionsScreen(),
          '/tutoring': (context) => const TutoringDirectoryScreen(),
          '/messages': (context) => const MessagesInboxScreen(),
          '/chats': (context) => const MessagesInboxScreen(),
          '/notifications': (context) => const NotificationsScreen(),
          '/me': (context) => const OwnProfileScreen(),
          '/me/edit': (context) => const EditProfileScreen(),
          '/verify-tutor': (context) => const VerifyTutorScreen(),
          '/admin': (context) => const AdminScreen(),
        },
        onGenerateRoute: (settings) {
          final uri = Uri.parse(settings.name ?? '');
          if (uri.pathSegments.isNotEmpty) {
            if (uri.pathSegments[0] == 'question') {
              final qId = uri.pathSegments.length > 1 ? uri.pathSegments[1] : '';
              return MaterialPageRoute(
                settings: settings,
                builder: (context) => QuestionDetailScreen(questionId: qId),
              );
            } else if (uri.pathSegments[0] == 'profile') {
              final uId = uri.pathSegments.length > 1 ? uri.pathSegments[1] : '';
              return MaterialPageRoute(
                settings: settings,
                builder: (context) => PublicProfileScreen(userId: uId),
              );
            } else if (uri.pathSegments[0] == 'chat') {
              final sId = uri.pathSegments.length > 1 ? uri.pathSegments[1] : '';
              return MaterialPageRoute(
                settings: settings,
                builder: (context) => TutoringChatScreen(sessionId: sId),
              );
            }
          }
          return MaterialPageRoute(
            settings: settings,
            builder: (context) => Scaffold(
              body: Center(
                child: Text('Route: ${settings.name}'),
              ),
            ),
          );
        },
      ),
    ),
  );
}
}
