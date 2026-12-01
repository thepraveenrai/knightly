import 'courses_advanced.dart';
import 'courses_beginner.dart';
import 'courses_intermediate.dart';
import 'lesson_models.dart';

export 'lesson_models.dart';

/// Every course in the app, in learning order.
abstract final class LessonCatalog {
  static const courses = <Course>[
    ...beginnerCourses,
    ...intermediateCourses,
    ...advancedCourses,
  ];

  static Iterable<Lesson> get allLessons => courses.expand((c) => c.lessons);

  static Lesson? lesson(String id) {
    for (final l in allLessons) {
      if (l.id == id) return l;
    }
    return null;
  }

  static Course? courseOf(String lessonId) {
    for (final c in courses) {
      if (c.lessons.any((l) => l.id == lessonId)) return c;
    }
    return null;
  }

  /// The lesson after [lessonId] in the same course, if any.
  static Lesson? nextInCourse(String lessonId) {
    final course = courseOf(lessonId);
    if (course == null) return null;
    final i = course.lessons.indexWhere((l) => l.id == lessonId);
    return i + 1 < course.lessons.length ? course.lessons[i + 1] : null;
  }

  /// First lesson not yet completed, in learning order.
  static Lesson? firstIncomplete(Set<String> completed) {
    for (final l in allLessons) {
      if (!completed.contains(l.id)) return l;
    }
    return null;
  }
}
