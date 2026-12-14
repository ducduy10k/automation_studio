/// Describes a project template available at creation time.
class ProjectTemplate {
  const ProjectTemplate({
    required this.id,
    required this.name,
    required this.description,
    required this.platforms,
    this.hasExampleTestCase = false,
  });

  final String id;
  final String name;
  final String description;
  final List<String> platforms;
  final bool hasExampleTestCase;

  static const List<ProjectTemplate> all = [
    ProjectTemplate(
      id: 'blank',
      name: 'Trống',
      description: 'Dự án trống với cấu trúc thư mục chuẩn.',
      platforms: [],
    ),
    ProjectTemplate(
      id: 'example-web',
      name: 'Web',
      description: 'Dự án tự động hóa kiểm thử ứng dụng web.',
      platforms: ['web'],
      hasExampleTestCase: true,
    ),
    ProjectTemplate(
      id: 'example-mobile',
      name: 'Mobile',
      description: 'Dự án tự động hóa kiểm thử ứng dụng di động.',
      platforms: ['mobile'],
      hasExampleTestCase: true,
    ),
    ProjectTemplate(
      id: 'example-web-mobile',
      name: 'Web + Mobile',
      description: 'Dự án kiểm thử cho cả ứng dụng web và di động.',
      platforms: ['web', 'mobile'],
      hasExampleTestCase: true,
    ),
  ];
}
