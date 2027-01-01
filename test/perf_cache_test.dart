import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lamhah_academy/core/perf_cache.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    LamhahPerfCache.instance.clearAll();
    await LamhahPerfCache.instance.initPersistent();
  });

  group('LamhahPerfCache Phase 1 & Phase 2 Tests', () {
    test('Set<String> persists to disk and survives simulated page refresh', () async {
      const uid = 'student-123';
      final key = LamhahCacheKeys.coursesCatalog(false);

      LamhahPerfCache.instance.set(
        key,
        {
          'categories': [
            {'id': 'cat-1', 'name': 'الطوارئ'},
          ],
          'courses': [
            {'id': 'c-1', 'title': 'دورة الإنعاش'},
          ],
          'enrolled': <String>{'c-1', 'c-2'},
          'favorites': <String>{'c-1'},
          'instructors': {'inst-1': 'د. أحمد'},
          'avgRatings': {'c-1': 4.8},
          'reviewCounts': {'c-1': 12},
          'progress': {'c-1': 0.5},
          'totalLessons': {'c-1': 10},
        },
        uid: uid,
      );

      // Simulate a full browser page refresh / app restart (RAM cleared, disk intact)
      LamhahPerfCache.instance.clearMemoryOnlyForTest();

      final restored = LamhahPerfCache.instance.get<Map<String, dynamic>>(
        key,
        uid: uid,
      );

      expect(restored, isNotNull);
      final enrolled = Set<String>.from(
        (restored!['enrolled'] as Iterable).map((e) => e.toString()),
      );
      final favorites = Set<String>.from(
        (restored['favorites'] as Iterable).map((e) => e.toString()),
      );
      expect(enrolled, equals({'c-1', 'c-2'}));
      expect(favorites, equals({'c-1'}));
      expect((restored['avgRatings'] as Map)['c-1'], equals(4.8));
      expect((restored['totalLessons'] as Map)['c-1'], equals(10));
    });

    test('CourseDetailPage SWR cache preserves sequentialLock, preventSeek, progress & locks across refresh', () async {
      const uid = 'student-456';
      final key = LamhahCacheKeys.courseDetail('course-99');

      LamhahPerfCache.instance.set(
        key,
        {
          'isEnrolled': true,
          'isAdmin': false,
          'sequentialLock': true,
          'preventSeek': true,
          'sections': [
            {'id': 'sec-1', 'title': 'الوحدة الأولى', 'sort_order': 1},
          ],
          'flatLessons': [
            {'id': 'l-1', 'section_id': 'sec-1', 'title': 'الدرس 1'},
            {'id': 'l-2', 'section_id': 'sec-1', 'title': 'الدرس 2'},
          ],
          'completedLessonIds': <String>{'l-1'},
          'lockedLessonIds': <String>{'l-2'},
          'lessonProgressMap': {
            'l-1': {'completed': true, 'watch_percent': 100},
          },
          'reviews': [],
        },
        uid: uid,
      );

      LamhahPerfCache.instance.clearMemoryOnlyForTest();

      final restored = LamhahPerfCache.instance.get<Map<String, dynamic>>(
        key,
        uid: uid,
      );
      expect(restored, isNotNull);
      expect(restored!['isEnrolled'], isTrue);
      expect(restored['sequentialLock'], isTrue);
      expect(restored['preventSeek'], isTrue);
      expect(
        Set<String>.from(restored['completedLessonIds'] as Iterable),
        equals({'l-1'}),
      );
      expect(
        Set<String>.from(restored['lockedLessonIds'] as Iterable),
        equals({'l-2'}),
      );
    });

    test('Strict user isolation: user B never sees user A cached data', () async {
      final key = LamhahCacheKeys.courseDetail('course-42');
      LamhahPerfCache.instance.set(
        key,
        {'isEnrolled': true, 'isAdmin': true},
        uid: 'user-A',
      );

      expect(
        LamhahPerfCache.instance.get<Map<String, dynamic>>(key, uid: 'user-B'),
        isNull,
      );
      expect(
        LamhahPerfCache.instance.get<Map<String, dynamic>>(key, uid: null),
        isNull,
      );
      expect(
        LamhahPerfCache.instance.get<Map<String, dynamic>>(key, uid: 'user-A'),
        isNotNull,
      );
    });

    test('Unified LamhahCacheKeys match expected canonical patterns', () {
      expect(LamhahCacheKeys.coursesCatalog(false), equals('courses_catalog_false'));
      expect(LamhahCacheKeys.coursesCatalog(true), equals('courses_catalog_true'));
      expect(LamhahCacheKeys.courseDetail('abc'), equals('course_detail_v1_abc'));
      expect(LamhahCacheKeys.lessonContent('l1'), equals('lesson_content_v1_l1'));
      expect(LamhahCacheKeys.coursesList, equals('courses_list_v1'));
    });

    test('invalidate removes both memory and disk entries', () async {
      const uid = 'student-789';
      final key = LamhahCacheKeys.courseDetail('course-7');
      LamhahPerfCache.instance.set(key, {'isEnrolled': false}, uid: uid);

      LamhahPerfCache.instance.invalidate(key, uid: uid);
      LamhahPerfCache.instance.clearMemoryOnlyForTest();

      expect(
        LamhahPerfCache.instance.get<Map<String, dynamic>>(key, uid: uid),
        isNull,
      );
    });
  });
}
