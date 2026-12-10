// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flame/game.dart';
import 'package:provider/provider.dart';

import 'package:e_ibadah/app.dart';
import 'package:e_ibadah/models/media_items.dart';
import 'package:e_ibadah/models/quiz.dart';
import 'package:e_ibadah/models/topic.dart';
import 'package:e_ibadah/screens/admin/admin_login_screen.dart';
import 'package:e_ibadah/screens/admin/manage_quiz_screen.dart';
import 'package:e_ibadah/screens/admin/manage_multimedia_screen.dart';
import 'package:e_ibadah/screens/student/student_login_screen.dart';
import 'package:e_ibadah/screens/student/quiz_play_screen.dart';
import 'package:e_ibadah/services/auth_service.dart';
import 'package:e_ibadah/services/data_service.dart';
import 'package:e_ibadah/widgets/frog_jump_game.dart';

void main() {
  testWidgets(
      'Admin login page exposes account registration while student page does not',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: AdminLoginScreen()));
    expect(find.text('Daftar Akaun Baru'), findsOneWidget);

    await tester.pumpWidget(const MaterialApp(home: StudentLoginScreen()));
    expect(find.text('Daftar Akaun Baru'), findsNothing);
  });

  testWidgets('App opens the student login page on mobile',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthService()),
          ChangeNotifierProvider(create: (_) => DataService()),
        ],
        child: const EIbadahApp(),
      ),
    );

    expect(find.byType(StudentLoginScreen), findsOneWidget);
    expect(find.byType(AdminLoginScreen), findsNothing);
  });

  testWidgets('Multimedia card fits when the filename is long',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(700, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final data = DataService()
      ..multimedia.add(
        MultimediaItem(
          id: 'media-id',
          title: 'Niat solat subuh',
          description: 'Panduan solat subuh',
          fileName: 'uploads/a_very_long_filename_for_a_video_file.mp4',
          topicRef: const TopicRef('topic-id', 'Solat Subuh'),
        ),
      );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: data,
        child: const MaterialApp(
          home: Scaffold(body: ManageMultimediaScreen()),
        ),
      ),
    );

    expect(find.byTooltip('Tonton video/animasi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Adding a quiz question scrolls to the new question',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final data = DataService()
      ..topics = [
        Topic(
          id: 'topic-id',
          title: 'Wudhuk',
          category: TopicCategory.wudhuk,
          description: '',
          steps: const [],
        ),
      ];

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: data,
        child: const MaterialApp(
          home: Scaffold(body: ManageQuizScreen()),
        ),
      ),
    );

    await tester.tap(find.text('Kuiz Baharu'));
    await tester.pumpAndSettle();
    expect(find.text('Soalan 1'), findsOneWidget);

    await tester.tap(find.text('Tambah Soalan'));
    await tester.pumpAndSettle();

    expect(find.text('Soalan 2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Student gets feedback after arranging jigsaw letters',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final quiz = Quiz(
      id: 'quiz-id',
      title: 'Jigsaw',
      topicId: 'topic-id',
      questions: [
        QuizQuestion(
          question: 'Lengkapkan perkataan',
          type: QuizQuestionType.jigsaw,
          correctAnswer: 'ab',
          options: const [],
          correctIndex: 0,
        ),
      ],
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthService()),
          ChangeNotifierProvider(create: (_) => DataService()),
        ],
        child: MaterialApp(home: QuizPlayScreen(quiz: quiz)),
      ),
    );

    expect(find.byType(GameWidget<FrogJumpGame>), findsOneWidget);
    expect(
        find.text('Seret huruf untuk melengkapkan perkataan:'), findsOneWidget);
    await tester.tap(find.byTooltip('Turunkan item').first);
    await tester.pumpAndSettle();
    expect(find.text('Semak jawapan'), findsOneWidget);

    await tester.tap(find.text('Semak jawapan'));
    await tester.pumpAndSettle();
    expect(find.text('Hebat! Katak anda melompat lebih jauh!'), findsOneWidget);
    final game = tester
        .widget<GameWidget<FrogJumpGame>>(find.byType(GameWidget<FrogJumpGame>))
        .game!;
    expect(game.jumpCount, 1);

    await tester.tap(find.text('Tamatkan permainan'));
    await tester.pumpAndSettle();
    expect(find.text('Skor anda: 1 / 1 (100%)'), findsOneWidget);

    await tester.tap(find.text('Main semula'));
    await tester.pumpAndSettle();
    expect(find.text('Lengkapkan perkataan'), findsOneWidget);
    final replayGame = tester
        .widget<GameWidget<FrogJumpGame>>(find.byType(GameWidget<FrogJumpGame>))
        .game!;
    expect(replayGame.jumpCount, 0);
    await tester.tap(find.byTooltip('Turunkan item').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Semak jawapan'));
    await tester.pumpAndSettle();
    expect(replayGame.jumpCount, 1);
  });

  testWidgets('Multiple-choice game reveals the right answer after a miss',
      (WidgetTester tester) async {
    final quiz = Quiz(
      id: 'quiz-id',
      title: 'Rukun Solat',
      topicId: 'topic-id',
      questions: [
        QuizQuestion(
          question: 'Apakah rukun pertama?',
          options: const ['Berdiri', 'Niat'],
          correctIndex: 1,
        ),
      ],
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthService()),
          ChangeNotifierProvider(create: (_) => DataService()),
        ],
        child: MaterialApp(home: QuizPlayScreen(quiz: quiz)),
      ),
    );

    await tester.tap(find.text('Berdiri'));
    await tester.pump();
    await tester.tap(find.text('Semak jawapan'));
    await tester.pumpAndSettle();

    expect(find.text('Belum tepat. Jawapan yang betul: Niat'), findsOneWidget);
    await tester.tap(find.text('Tamatkan permainan'));
    await tester.pumpAndSettle();
    expect(find.text('Skor anda: 0 / 1 (0%)'), findsOneWidget);
  });
}
