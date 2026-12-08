import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/aqentra_button.dart';
import '../../models/question_model.dart';
import '../../state/app_state.dart';
import '../feed/widgets/question_card.dart';

class MyQuestionsScreen extends StatelessWidget {
  final void Function(String route)? onNavigate;

  const MyQuestionsScreen({super.key, this.onNavigate});

  void _navigateTo(BuildContext context, String route) {
    if (onNavigate != null) {
      onNavigate!(route);
    } else {
      Navigator.of(context).pushNamed(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = AqentraScope.of(context);
    final currentUserId = appState.currentUserId ?? 'user_alex';

    final myQuestions = appState.questions.where((q) => q.authorId == currentUserId).toList();
    final answeredQuestions = myQuestions.where((q) => q.answerCount > 0).toList();
    final openQuestions = myQuestions.where((q) => q.answerCount == 0).toList();

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        appBar: AppBar(
          title: Text(
            'My Questions',
            style: AppTypography.titleLarge.copyWith(fontSize: 18),
          ),
          backgroundColor: AppColors.cardBg,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: AppColors.obsidian),
            onPressed: () {
              if (Navigator.canPop(context)) {
                Navigator.of(context).pop();
              } else if (onNavigate != null) {
                onNavigate!('/feed');
              }
            },
          ),
          bottom: TabBar(
            labelColor: AppColors.blurple,
            unselectedLabelColor: AppColors.slate,
            indicatorColor: AppColors.blurple,
            indicatorWeight: 3,
            labelStyle: AppTypography.titleMedium.copyWith(fontSize: 14),
            tabs: [
              Tab(text: 'All (${myQuestions.length})'),
              Tab(text: 'Answered (${answeredQuestions.length})'),
              Tab(text: 'Open (${openQuestions.length})'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildList(context, myQuestions, 'You haven\'t asked any questions yet.', appState),
            _buildList(context, answeredQuestions, 'No answered questions yet.', appState),
            _buildList(context, openQuestions, 'No open questions waiting for answers.', appState),
          ],
        ),
      ),
    );
  }

  Widget _buildList(
    BuildContext context,
    List<Question> questions,
    String emptyMessage,
    AppState appState,
  ) {
    if (questions.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.blurpleLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.help_outline_rounded, size: 44, color: AppColors.blurple),
              ),
              const SizedBox(height: 16),
              Text(
                emptyMessage,
                textAlign: TextAlign.center,
                style: AppTypography.titleMedium.copyWith(color: AppColors.obsidian),
              ),
              const SizedBox(height: 8),
              Text(
                'Get quick peer answers from students in your courses.',
                textAlign: TextAlign.center,
                style: AppTypography.bodySmall.copyWith(color: AppColors.slate),
              ),
              const SizedBox(height: 24),
              AqentraButton(
                label: 'Ask a Question →',
                variant: ButtonVariant.primary,
                onPressed: () => _navigateTo(context, '/ask'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 12),
      itemCount: questions.length,
      itemBuilder: (context, index) {
        final q = questions[index];
        return QuestionCard(
          question: q,
          onTap: () => _navigateTo(context, '/question/${q.id}'),
          onLike: () => appState.toggleLikeQuestion(q.id),
        );
      },
    );
  }
}
