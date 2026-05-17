class Solution {
  final int id;
  final String category;
  final String title;
  final String description;
  final List<String> tags;

  Solution({
    required this.id,
    required this.category,
    required this.title,
    required this.description,
    required this.tags,
  });

  factory Solution.fromJson(Map<String, dynamic> json) {
    return Solution(
      id: json['id'] ?? 0,
      category: json['category'] ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      tags: List<String>.from(json['tags'] ?? []),
    );
  }
}