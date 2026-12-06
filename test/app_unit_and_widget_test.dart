import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:usitask/core/config/api_config.dart';
import 'package:usitask/core/services/notification_service.dart';
import 'package:usitask/core/services/storage_service.dart';
import 'package:usitask/core/theme/app_theme.dart';
import 'package:usitask/l10n/app_localizations.dart';
import 'package:usitask/models/assignment.dart';
import 'package:usitask/models/course.dart';
import 'package:usitask/models/user.dart';
import 'package:usitask/providers/announcement_provider.dart';
import 'package:usitask/providers/assignment_provider.dart';
import 'package:usitask/providers/auth_provider.dart';
import 'package:usitask/providers/course_provider.dart';
import 'package:usitask/providers/locale_provider.dart';
import 'package:usitask/providers/notification_provider.dart';
import 'package:usitask/screens/login_screen.dart';
import 'package:usitask/widgets/assignment_card.dart';
import 'package:usitask/widgets/countdown_timer_widget.dart';
import 'package:usitask/widgets/empty_state_widget.dart';
import 'package:usitask/widgets/main_drawer.dart';

void main() {
  group('1. Business Logic and Model Unit Tests', () {
    test('User role getters work correctly', () {
      final student = User(id: 1, fullName: 'Student', email: 's@u.edu', username: 's', role: 'Student');
      final rep = User(id: 2, fullName: 'Rep', email: 'r@u.edu', username: 'r', role: 'Representative');
      final admin = User(id: 3, fullName: 'Admin', email: 'a@u.edu', username: 'a', role: 'Admin');

      expect(student.isStudent, true);
      expect(student.isRepresentative, false);
      expect(student.isAdmin, false);

      expect(rep.isRepresentative, true);
      expect(rep.isAdmin, false);

      expect(admin.isAdmin, true);
      expect(admin.isRepresentative, true); // Admin has representative capabilities
    });

    test('Assignment Status Enum mapping works both ways', () {
      expect(AssignmentStatusType.fromInt(0), AssignmentStatusType.notStarted);
      expect(AssignmentStatusType.fromInt(1), AssignmentStatusType.inProgress);
      expect(AssignmentStatusType.fromInt(2), AssignmentStatusType.completed);

      expect(AssignmentStatusType.notStarted.toInt(), 0);
      expect(AssignmentStatusType.inProgress.toInt(), 1);
      expect(AssignmentStatusType.completed.toInt(), 2);
    });

    test('Assignment deadline countdown calculations', () {
      final futureDeadline = DateTime.now().toUtc().add(const Duration(days: 3, hours: 2));
      final assignment = Assignment(
        id: 1,
        courseId: 10,
        courseNameAr: 'هندسة برمجيات',
        courseNameEn: 'Software Engineering',
        courseCode: 'CS401',
        doctorName: 'د. عبد الرزاق',
        cohortId: 1,
        cohortName: 'IT23',
        title: 'واجب UML',
        description: 'رسم مخططات',
        instructions: 'PDF فقط',
        publicationDateUtc: DateTime.now().toUtc().subtract(const Duration(days: 1)),
        deadlineUtc: futureDeadline,
        createdByUserId: 1,
        createdByUserName: 'أحمد',
        isPublished: true,
        isCancelled: false,
        createdAtUtc: DateTime.now().toUtc().subtract(const Duration(days: 1)),
        userStatus: AssignmentStatusType.notStarted,
        attachments: [],
      );

      expect(assignment.isOverdue, false);
      expect(assignment.remainingTime.inDays >= 2, true);
    });

    test('Overdue assignment logic', () {
      final pastDeadline = DateTime.now().toUtc().subtract(const Duration(days: 2));
      final overdueAssignment = Assignment(
        id: 2,
        courseId: 10,
        courseNameAr: 'أمن معلومات',
        courseNameEn: 'Security',
        courseCode: 'CS403',
        doctorName: 'د. سمير',
        cohortId: 1,
        cohortName: 'IT23',
        title: 'واجب تشفير',
        description: 'AES',
        instructions: 'تشفير',
        publicationDateUtc: DateTime.now().toUtc().subtract(const Duration(days: 5)),
        deadlineUtc: pastDeadline,
        createdByUserId: 1,
        createdByUserName: 'أحمد',
        isPublished: true,
        isCancelled: false,
        createdAtUtc: DateTime.now().toUtc().subtract(const Duration(days: 5)),
        userStatus: AssignmentStatusType.notStarted,
        attachments: [],
      );

      expect(overdueAssignment.isOverdue, true);

      // If marked completed, should not be considered overdue
      final completedAssignment = Assignment(
        id: 3,
        courseId: 10,
        courseNameAr: 'أمن معلومات',
        courseNameEn: 'Security',
        courseCode: 'CS403',
        doctorName: 'د. سمير',
        cohortId: 1,
        cohortName: 'IT23',
        title: 'واجب تشفير',
        description: 'AES',
        instructions: 'تشفير',
        publicationDateUtc: DateTime.now().toUtc().subtract(const Duration(days: 5)),
        deadlineUtc: pastDeadline,
        createdByUserId: 1,
        createdByUserName: 'أحمد',
        isPublished: true,
        isCancelled: false,
        createdAtUtc: DateTime.now().toUtc().subtract(const Duration(days: 5)),
        userStatus: AssignmentStatusType.completed,
        attachments: [],
      );

      expect(completedAssignment.isOverdue, false);
    });

    test('Course localization method returns correct language', () {
      final course = Course(
        id: 1,
        cohortId: 1,
        nameAr: 'برمجة متقدمة',
        nameEn: 'Advanced Programming',
        code: 'CS201',
        doctorName: 'د. خالد',
      );

      expect(course.localizedName('ar'), 'برمجة متقدمة');
      expect(course.localizedName('en'), 'Advanced Programming');
    });
  });

  group('2. Widget and Localization Tests', () {
    Widget createLocalizedWidget({required Widget child, Locale locale = const Locale('ar')}) {
      return MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: AppTheme.lightTheme,
        home: Scaffold(body: child),
      );
    }

    testWidgets('EmptyStateWidget renders title, icon, and button', (tester) async {
      bool buttonPressed = false;

      await tester.pumpWidget(
        createLocalizedWidget(
          child: EmptyStateWidget(
            icon: Icons.assignment_outlined,
            title: 'لا توجد مهام',
            subtitle: 'جميع المهام مكتملة',
            buttonText: 'تحديث',
            onButtonPressed: () => buttonPressed = true,
          ),
        ),
      );

      expect(find.text('لا توجد مهام'), findsOneWidget);
      expect(find.text('جميع المهام مكتملة'), findsOneWidget);
      expect(find.text('تحديث'), findsOneWidget);
      expect(find.byIcon(Icons.assignment_outlined), findsOneWidget);

      await tester.tap(find.text('تحديث'));
      expect(buttonPressed, true);
    });

    testWidgets('CountdownTimerWidget displays completed status correctly in Arabic', (tester) async {
      await tester.pumpWidget(
        createLocalizedWidget(
          child: CountdownTimerWidget(
            deadlineUtc: DateTime.now().toUtc().add(const Duration(days: 1)),
            isCompleted: true,
          ),
        ),
      );
      await tester.pump();

      expect(find.text('أنجزت التكليف'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle), findsOneWidget);
    });

    testWidgets('CountdownTimerWidget displays completed status correctly in English', (tester) async {
      await tester.pumpWidget(
        createLocalizedWidget(
          locale: const Locale('en'),
          child: CountdownTimerWidget(
            deadlineUtc: DateTime.now().toUtc().add(const Duration(days: 1)),
            isCompleted: true,
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Completed'), findsOneWidget);
    });

    testWidgets('AssignmentCard renders course code, title, and responds to tap', (tester) async {
      bool cardTapped = false;
      final assignment = Assignment(
        id: 10,
        courseId: 1,
        courseNameAr: 'هندسة البرمجيات',
        courseNameEn: 'Software Engineering',
        courseCode: 'CS401',
        doctorName: 'د. عبد الرزاق',
        cohortId: 1,
        cohortName: 'IT23',
        title: 'مشروع التخرج المرحلة الأولى',
        description: 'إعداد وثيقة المشروع والمخططات الأساسية',
        instructions: 'تسليم PDF',
        publicationDateUtc: DateTime.now().toUtc(),
        deadlineUtc: DateTime.now().toUtc().add(const Duration(days: 5)),
        createdByUserId: 1,
        createdByUserName: 'أحمد',
        isPublished: true,
        isCancelled: false,
        createdAtUtc: DateTime.now().toUtc(),
        userStatus: AssignmentStatusType.inProgress,
        attachments: [],
      );

      await tester.pumpWidget(
        createLocalizedWidget(
          child: AssignmentCard(
            assignment: assignment,
            onTap: () => cardTapped = true,
          ),
        ),
      );
      await tester.pump();

      expect(find.text('مشروع التخرج المرحلة الأولى'), findsOneWidget);
      expect(find.textContaining('CS401'), findsOneWidget);
      expect(find.text('جاري العمل عليه'), findsOneWidget);

      await tester.tap(find.text('مشروع التخرج المرحلة الأولى'));
      expect(cardTapped, true);
    });

    test('StudentSubmission model parses and Assignment evaluates submission status', () {
      final sub = StudentSubmission(
        id: 1,
        assignmentId: 10,
        userId: 2,
        studentName: 'محمد أحمد',
        studentId: '44101',
        originalFileName: 'report.pdf',
        formattedFileName: '44101_محمد_أحمد_تقرير.pdf',
        extension: '.pdf',
        fileSize: 1024 * 500,
        contentType: 'application/pdf',
        status: 1,
        isLate: false,
        version: 1,
        submittedAtUtc: DateTime.now().toUtc(),
        downloadUrl: 'http://localhost/download',
      );

      final assignment = Assignment(
        id: 10,
        courseId: 1,
        courseNameAr: 'هندسة',
        courseNameEn: 'Eng',
        courseCode: 'CS401',
        doctorName: 'د. عبد الرزاق',
        cohortId: 1,
        cohortName: 'IT23',
        title: 'واجب',
        description: 'وصف',
        instructions: 'تعليمات',
        publicationDateUtc: DateTime.now().toUtc(),
        deadlineUtc: DateTime.now().toUtc().add(const Duration(days: 1)),
        createdByUserId: 1,
        createdByUserName: 'مندوب',
        isPublished: true,
        isCancelled: false,
        createdAtUtc: DateTime.now().toUtc(),
        userStatus: AssignmentStatusType.notStarted,
        attachments: [],
        allowedExtensions: '.pdf,.cs',
        maxFileSizeMB: 15,
        allowReplacement: true,
        allowLateSubmission: true,
        mySubmission: sub,
      );

      expect(assignment.isSubmitted, true);
      expect(assignment.isSubmissionLate, false);
      expect(assignment.isOverdue, false);
    });

    testWidgets('AssignmentCard displays submitted badge when submission is present', (tester) async {
      final sub = StudentSubmission(
        id: 1,
        assignmentId: 11,
        userId: 2,
        studentName: 'محمد',
        studentId: '44101',
        originalFileName: 'report.pdf',
        formattedFileName: '44101_محمد_تقرير.pdf',
        extension: '.pdf',
        fileSize: 1024,
        contentType: 'application/pdf',
        status: 1,
        isLate: false,
        version: 1,
        submittedAtUtc: DateTime.now().toUtc(),
        downloadUrl: 'http://localhost/download',
      );

      final assignment = Assignment(
        id: 11,
        courseId: 1,
        courseNameAr: 'شبكات',
        courseNameEn: 'Networks',
        courseCode: 'NET101',
        doctorName: 'د. سمير',
        cohortId: 1,
        cohortName: 'IT23',
        title: 'واجب بروتوكول TCP',
        description: 'دراسة',
        instructions: 'ملف',
        publicationDateUtc: DateTime.now().toUtc(),
        deadlineUtc: DateTime.now().toUtc().add(const Duration(days: 1)),
        createdByUserId: 1,
        createdByUserName: 'مندوب',
        isPublished: true,
        isCancelled: false,
        createdAtUtc: DateTime.now().toUtc(),
        userStatus: AssignmentStatusType.completed,
        attachments: [],
        mySubmission: sub,
      );

      await tester.pumpWidget(
        createLocalizedWidget(
          child: AssignmentCard(
            assignment: assignment,
            onTap: () {},
          ),
        ),
      );
      await tester.pump();

      expect(find.text('تم التسليم في الموعد'), findsOneWidget);
    });

    test('LocalNotificationService initializes safely on iOS target platform', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      IOSFlutterLocalNotificationsPlugin.registerWith();

      const channel = MethodChannel('dexterous.com/flutter/local_notifications');
      String? invokedMethod;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (call) async {
          invokedMethod = call.method;
          if (call.method == 'initialize') return true;
          return null;
        },
      );

      try {
        await LocalNotificationService.initialize();
        expect(invokedMethod, 'initialize');
      } finally {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
        debugDefaultTargetPlatformOverride = null;
      }
    });

    test('LocalNotificationService schedules OS deadline reminders', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      IOSFlutterLocalNotificationsPlugin.registerWith();

      const channel = MethodChannel('dexterous.com/flutter/local_notifications');
      final calls = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (call) async {
          calls.add(call.method);
          if (call.method == 'initialize') return true;
          return null;
        },
      );

      final assignment = Assignment(
        id: 77,
        courseId: 1,
        courseNameAr: 'برمجة',
        courseNameEn: 'Programming',
        courseCode: 'CS101',
        doctorName: 'د. علي',
        cohortId: 1,
        cohortName: 'IT23',
        title: 'مشروع',
        description: 'وصف',
        instructions: 'تعليمات',
        publicationDateUtc: DateTime.now().toUtc(),
        deadlineUtc: DateTime.now().toUtc().add(const Duration(days: 5)),
        createdByUserId: 1,
        createdByUserName: 'مندوب',
        isPublished: true,
        isCancelled: false,
        createdAtUtc: DateTime.now().toUtc(),
        userStatus: AssignmentStatusType.notStarted,
        attachments: [],
      );

      try {
        await LocalNotificationService.scheduleAssignmentReminders(assignment);
        expect(calls.where((m) => m == 'zonedSchedule').length, 3);
      } finally {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
        debugDefaultTargetPlatformOverride = null;
      }
    });

    test('AuthProvider restores persisted session and clears it on logout', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});

      final user = User(
        id: 10,
        fullName: 'طالب تجريبي',
        email: 's@usitask.edu',
        username: 'student_test',
        role: 'Student',
      );
      await StorageService.saveTokens(token: 'jwt_token_123', refreshToken: 'refresh_123');
      await StorageService.saveUser(user);

      final auth = AuthProvider();
      await auth.ensureAuthChecked();
      expect(auth.isAuthenticated, true);
      expect(auth.user?.email, 's@usitask.edu');

      await auth.logout();
      expect(auth.isAuthenticated, false);
      expect(await StorageService.getToken(), isNull);
      expect(await StorageService.getUser(), isNull);
    });

    testWidgets('MainDrawer logout button logs out and navigates to LoginScreen', (tester) async {
      SharedPreferences.setMockInitialValues({});
      const secureChannel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
      final secureStore = <String, String>{};
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        secureChannel,
        (call) async {
          final args = call.arguments as Map<dynamic, dynamic>?;
          final key = args?['key'] as String?;
          switch (call.method) {
            case 'write':
              if (key != null && args?['value'] != null) {
                secureStore[key] = args!['value'] as String;
              }
              return null;
            case 'read':
              return key != null ? secureStore[key] : null;
            case 'delete':
              if (key != null) secureStore.remove(key);
              return null;
            default:
              return null;
          }
        },
      );

      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(secureChannel, null);
      });

      await StorageService.saveTokens(token: 'jwt_token_123', refreshToken: 'refresh_123');
      await StorageService.saveUser(User(
        id: 10,
        fullName: 'طالب تجريبي',
        email: 's@usitask.edu',
        username: 'student_test',
        role: 'Student',
      ));

      final auth = AuthProvider();
      await auth.ensureAuthChecked();
      expect(auth.isAuthenticated, true);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => LocaleProvider()),
            ChangeNotifierProvider.value(value: auth),
            ChangeNotifierProvider(create: (_) => AssignmentProvider()),
            ChangeNotifierProvider(create: (_) => AnnouncementProvider()),
            ChangeNotifierProvider(create: (_) => NotificationProvider()),
            ChangeNotifierProvider(create: (_) => CourseProvider()),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: Scaffold(
              appBar: AppBar(title: const Text('Home')),
              drawer: const MainDrawer(currentRoute: 'home'),
              body: const Center(child: Text('HomeBody')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open drawer
      final scaffoldState = tester.state<ScaffoldState>(find.byType(Scaffold));
      scaffoldState.openDrawer();
      await tester.pumpAndSettle();

      // Tap logout in drawer
      await tester.tap(find.text('تسجيل الخروج'));
      await tester.pumpAndSettle();

      // Confirm logout dialog
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.widgetWithText(ElevatedButton, 'تسجيل الخروج'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(auth.isAuthenticated, false);
      expect(find.byType(LoginScreen), findsOneWidget);
    });

    test('ApiConfig defaults to Cloudflare Tunnel URL and resolves proxy URLs', () {
      ApiConfig.resetToDefault();
      expect(
        ApiConfig.baseUrl,
        'https://extraordinary-frequencies-bare-easily.trycloudflare.com',
      );
      expect(ApiConfig.isLocalDevUrl(ApiConfig.baseUrl), false);
      expect(
        ApiConfig.resolveUrl('http://localhost:5000/api/files/download/assignment/abc.pdf'),
        'https://extraordinary-frequencies-bare-easily.trycloudflare.com/api/files/download/assignment/abc.pdf',
      );

      final err530 = DioException(
        requestOptions: RequestOptions(path: '/api/auth/login'),
        response: Response(requestOptions: RequestOptions(path: '/api/auth/login'), statusCode: 530),
        type: DioExceptionType.badResponse,
      );
      expect(ApiErrorHelper.formatError(err530), contains('تعذر الوصول إلى الخادم'));
    });

    testWidgets('LoginScreen contains no demo accounts or hardcoded passwords', (tester) async {
      SharedPreferences.setMockInitialValues({});
      const secureChannel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        secureChannel,
        (_) async => null,
      );
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(secureChannel, null);
      });

      final auth = AuthProvider();
      await auth.ensureAuthChecked();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => LocaleProvider()),
            ChangeNotifierProvider.value(value: auth),
          ],
          child: const MaterialApp(
            locale: Locale('ar'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: LoginScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('student@usitask.edu'), findsNothing);
      expect(find.textContaining('StudentPassword123!'), findsNothing);
      expect(find.textContaining('AdminPassword123!'), findsNothing);
      expect(find.textContaining('Demo Accounts'), findsNothing);
    });
  });
}
