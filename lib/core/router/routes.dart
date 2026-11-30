/// All route paths in one place, so screens never hard-code strings.
class Routes {
  Routes._();

  // Shown while the sign-in state is still loading
  static const splash = '/splash';

  // Auth
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';

  // Bottom navigation roots
  static const home = '/home';
  static const resumes = '/resumes';
  static const tools = '/tools';
  static const profile = '/profile';

  // Resumes
  static const resumeNew = '/resumes/new';
  static const resumeImport = '/resumes/import';
  static String resumeDetail(String id) => '/resumes/$id';
  static String resumeEdit(String id) => '/resumes/$id/edit';
  static String resumeVersions(String id) => '/resumes/$id/versions';
  static String resumeCompare(String id, {String? a, String? b}) {
    final q = <String>[if (a != null) 'a=$a', if (b != null) 'b=$b'];
    return '/resumes/$id/compare${q.isEmpty ? '' : '?${q.join('&')}'}';
  }

  static String resumeExport(String id) => '/resumes/$id/export';

  // Templates
  static const templates = '/templates';

  // AI tools
  static const analyzer = '/tools/analyzer';
  static const improver = '/tools/improver';
  static const matcher = '/tools/matcher';
  static const coverLetter = '/tools/cover-letter';
  static const chat = '/tools/chat';
  static const linkedin = '/tools/linkedin';
  static const skills = '/tools/skills';
  static const careers = '/tools/careers';
  static const documents = '/tools/documents';

  /// Appends `?resume=<id>` so a tool opens with that resume pre-selected.
  static String withResume(String path, String resumeId) => '$path?resume=$resumeId';
}
