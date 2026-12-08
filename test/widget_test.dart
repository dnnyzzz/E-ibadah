// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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

  testWidgets('Student can reorder jigsaw letters and submit the answer',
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

    expect(
        find.text('Seret huruf untuk melengkapkan perkataan:'), findsOneWidget);
    ElevatedButton submitButton() => tester
        .widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Hantar'));
    expect(submitButton().onPressed, isNull);

    await tester.tap(find.byTooltip('Turunkan item').first);
    await tester.pumpAndSettle();
    expect(submitButton().onPressed, isNotNull);

    await tester.tap(find.text('Hantar'));
    await tester.pumpAndSettle();
    expect(find.text('Skor anda: 1 / 1 (100%)'), findsOneWidget);
  });
}
