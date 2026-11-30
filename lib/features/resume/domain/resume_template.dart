/// Visual layouts available for PDF export.
class ResumeTemplate {
  const ResumeTemplate({
    required this.id,
    required this.name,
    required this.description,
    required this.bestFor,
  });

  final String id;
  final String name;
  final String description;
  final String bestFor;

  static const classic = ResumeTemplate(
    id: 'classic',
    name: 'Classic',
    description: 'Single column, black text, centered header. Very ATS-friendly.',
    bestFor: 'Corporate, finance, government roles',
  );

  static const modern = ResumeTemplate(
    id: 'modern',
    name: 'Modern',
    description: 'Navy header band with blue section titles and clean spacing.',
    bestFor: 'Tech, product, marketing roles',
  );

  static const compact = ResumeTemplate(
    id: 'compact',
    name: 'Compact',
    description: 'Smaller type and tight spacing to fit more on one page.',
    bestFor: 'Long experience lists, career changers',
  );

  static const all = [classic, modern, compact];

  static ResumeTemplate byId(String id) =>
      all.firstWhere((t) => t.id == id, orElse: () => classic);
}
