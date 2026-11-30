// The structured content of a resume. Plain Dart: no Firebase or Flutter imports.
// `toJson` / `fromJson` use the same shape as the backend `parse_resume` task.

String _str(Object? v) => v is String ? v : '';

List<String> _strList(Object? v) =>
    v is List ? v.whereType<String>().map((s) => s.trim()).where((s) => s.isNotEmpty).toList() : <String>[];

List<Map<String, dynamic>> _mapList(Object? v) => v is List
    ? v.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList()
    : <Map<String, dynamic>>[];

class ExperienceItem {
  const ExperienceItem({
    this.company = '',
    this.title = '',
    this.location = '',
    this.start = '',
    this.end = '',
    this.current = false,
    this.bullets = const [],
  });

  final String company;
  final String title;
  final String location;
  final String start;
  final String end;
  final bool current;
  final List<String> bullets;

  bool get isEmpty => company.isEmpty && title.isEmpty && bullets.isEmpty;

  factory ExperienceItem.fromJson(Map<String, dynamic> j) => ExperienceItem(
        company: _str(j['company']),
        title: _str(j['title']),
        location: _str(j['location']),
        start: _str(j['start']),
        end: _str(j['end']),
        current: j['current'] == true,
        bullets: _strList(j['bullets']),
      );

  Map<String, dynamic> toJson() => {
        'company': company,
        'title': title,
        'location': location,
        'start': start,
        'end': end,
        'current': current,
        'bullets': bullets,
      };
}

class EducationItem {
  const EducationItem({
    this.school = '',
    this.degree = '',
    this.field = '',
    this.start = '',
    this.end = '',
  });

  final String school;
  final String degree;
  final String field;
  final String start;
  final String end;

  bool get isEmpty => school.isEmpty && degree.isEmpty && field.isEmpty;

  factory EducationItem.fromJson(Map<String, dynamic> j) => EducationItem(
        school: _str(j['school']),
        degree: _str(j['degree']),
        field: _str(j['field']),
        start: _str(j['start']),
        end: _str(j['end']),
      );

  Map<String, dynamic> toJson() => {
        'school': school,
        'degree': degree,
        'field': field,
        'start': start,
        'end': end,
      };
}

class ProjectItem {
  const ProjectItem({this.name = '', this.description = '', this.link = ''});

  final String name;
  final String description;
  final String link;

  bool get isEmpty => name.isEmpty && description.isEmpty;

  factory ProjectItem.fromJson(Map<String, dynamic> j) => ProjectItem(
        name: _str(j['name']),
        description: _str(j['description']),
        link: _str(j['link']),
      );

  Map<String, dynamic> toJson() => {'name': name, 'description': description, 'link': link};
}

class ResumeContent {
  const ResumeContent({
    this.fullName = '',
    this.email = '',
    this.phone = '',
    this.location = '',
    this.headline = '',
    this.links = const [],
    this.summary = '',
    this.experience = const [],
    this.education = const [],
    this.skills = const [],
    this.projects = const [],
    this.certifications = const [],
  });

  static const ResumeContent empty = ResumeContent();

  final String fullName;
  final String email;
  final String phone;
  final String location;
  final String headline;
  final List<String> links;
  final String summary;
  final List<ExperienceItem> experience;
  final List<EducationItem> education;
  final List<String> skills;
  final List<ProjectItem> projects;
  final List<String> certifications;

  factory ResumeContent.fromJson(Map<String, dynamic> j) => ResumeContent(
        fullName: _str(j['fullName']),
        email: _str(j['email']),
        phone: _str(j['phone']),
        location: _str(j['location']),
        headline: _str(j['headline']),
        links: _strList(j['links']),
        summary: _str(j['summary']),
        experience: _mapList(j['experience']).map(ExperienceItem.fromJson).toList(),
        education: _mapList(j['education']).map(EducationItem.fromJson).toList(),
        skills: _strList(j['skills']),
        projects: _mapList(j['projects']).map(ProjectItem.fromJson).toList(),
        certifications: _strList(j['certifications']),
      );

  Map<String, dynamic> toJson() => {
        'fullName': fullName,
        'email': email,
        'phone': phone,
        'location': location,
        'headline': headline,
        'links': links,
        'summary': summary,
        'experience': experience.map((e) => e.toJson()).toList(),
        'education': education.map((e) => e.toJson()).toList(),
        'skills': skills,
        'projects': projects.map((e) => e.toJson()).toList(),
        'certifications': certifications,
      };

  /// True when there is nothing meaningful to analyze or export.
  bool get isBlank => toPlainText().trim().isEmpty;

  /// Readable text version. Used as AI input, for version diffs and for plain copy.
  String toPlainText() {
    final b = StringBuffer();
    void line(String s) {
      if (s.trim().isNotEmpty) b.writeln(s.trim());
    }

    void section(String title) {
      b
        ..writeln()
        ..writeln(title);
    }

    line(fullName);
    line(headline);
    line([email, phone, location].where((s) => s.trim().isNotEmpty).join(' | '));
    for (final l in links) {
      line(l);
    }

    if (summary.trim().isNotEmpty) {
      section('SUMMARY');
      line(summary);
    }

    final exp = experience.where((e) => !e.isEmpty).toList();
    if (exp.isNotEmpty) {
      section('EXPERIENCE');
      for (final e in exp) {
        final dates = [e.start, if (e.current) 'Present' else e.end]
            .where((s) => s.trim().isNotEmpty)
            .join(' - ');
        final head = [
          [e.title, e.company].where((s) => s.trim().isNotEmpty).join(', '),
          e.location,
          dates,
        ].where((s) => s.trim().isNotEmpty).join(' | ');
        line(head);
        for (final bullet in e.bullets) {
          line('- $bullet');
        }
      }
    }

    final edu = education.where((e) => !e.isEmpty).toList();
    if (edu.isNotEmpty) {
      section('EDUCATION');
      for (final e in edu) {
        final dates = [e.start, e.end].where((s) => s.trim().isNotEmpty).join(' - ');
        line([
          [e.degree, e.field].where((s) => s.trim().isNotEmpty).join(' in '),
          e.school,
          dates,
        ].where((s) => s.trim().isNotEmpty).join(' | '));
      }
    }

    if (skills.isNotEmpty) {
      section('SKILLS');
      line(skills.join(', '));
    }

    final proj = projects.where((p) => !p.isEmpty).toList();
    if (proj.isNotEmpty) {
      section('PROJECTS');
      for (final p in proj) {
        line([p.name, p.link].where((s) => s.trim().isNotEmpty).join(' | '));
        line(p.description);
      }
    }

    if (certifications.isNotEmpty) {
      section('CERTIFICATIONS');
      for (final c in certifications) {
        line('- $c');
      }
    }
    return b.toString().trim();
  }

  /// Replaces [original] with [improved] in the free-text fields (headline, summary,
  /// bullets, project descriptions). Returns null when [original] was not found, so the
  /// caller can tell the user instead of silently doing nothing.
  ResumeContent? replaceText(String original, String improved) {
    final needle = original.trim().replaceFirst(RegExp(r'^[-•*]\s*'), '');
    if (needle.isEmpty) return null;
    var changed = false;

    String swap(String s) {
      if (s.contains(needle)) {
        changed = true;
        return s.replaceAll(needle, improved.trim().replaceFirst(RegExp(r'^[-•*]\s*'), ''));
      }
      return s;
    }

    final next = ResumeContent(
      fullName: fullName,
      email: email,
      phone: phone,
      location: location,
      headline: swap(headline),
      links: links,
      summary: swap(summary),
      experience: experience
          .map((e) => ExperienceItem(
                company: e.company,
                title: e.title,
                location: e.location,
                start: e.start,
                end: e.end,
                current: e.current,
                bullets: e.bullets.map(swap).toList(),
              ))
          .toList(),
      education: education,
      skills: skills,
      projects: projects
          .map((p) => ProjectItem(name: p.name, description: swap(p.description), link: p.link))
          .toList(),
      certifications: certifications,
    );
    return changed ? next : null;
  }
}
