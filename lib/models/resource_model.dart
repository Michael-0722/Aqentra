class StudyResource {
  final String id;
  final String uploaderId;
  final String? uploaderName;
  final String title;
  final String subject;
  final String resourceType; // Notes, PDFs, Slides, Practice
  final String fileUrl;
  final int downloadCount;
  final double rating;
  final DateTime createdAt;

  const StudyResource({
    required this.id,
    required this.uploaderId,
    this.uploaderName,
    required this.title,
    required this.subject,
    required this.resourceType,
    required this.fileUrl,
    this.downloadCount = 0,
    this.rating = 5.0,
    required this.createdAt,
  });

  factory StudyResource.fromJson(Map<String, dynamic> json) {
    return StudyResource(
      id: json['id'] as String? ?? '',
      uploaderId: json['uploader_id'] as String? ?? json['uploaderId'] as String? ?? '',
      uploaderName: json['uploader_name'] as String? ?? json['uploaderName'] as String?,
      title: json['title'] as String? ?? '',
      subject: json['subject'] as String? ?? 'General',
      resourceType: json['resource_type'] as String? ?? json['resourceType'] as String? ?? 'Notes',
      fileUrl: json['file_url'] as String? ?? json['fileUrl'] as String? ?? '',
      downloadCount: (json['download_count'] as num?)?.toInt() ?? (json['downloadCount'] as num?)?.toInt() ?? 0,
      rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : (json['createdAt'] != null
              ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
              : DateTime.now()),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'uploader_id': uploaderId,
      'uploader_name': uploaderName,
      'title': title,
      'subject': subject,
      'resource_type': resourceType,
      'file_url': fileUrl,
      'download_count': downloadCount,
      'rating': rating,
      'created_at': createdAt.toIso8601String(),
    };
  }

  StudyResource copyWith({
    String? id,
    String? uploaderId,
    String? uploaderName,
    String? title,
    String? subject,
    String? resourceType,
    String? fileUrl,
    int? downloadCount,
    double? rating,
    DateTime? createdAt,
  }) {
    return StudyResource(
      id: id ?? this.id,
      uploaderId: uploaderId ?? this.uploaderId,
      uploaderName: uploaderName ?? this.uploaderName,
      title: title ?? this.title,
      subject: subject ?? this.subject,
      resourceType: resourceType ?? this.resourceType,
      fileUrl: fileUrl ?? this.fileUrl,
      downloadCount: downloadCount ?? this.downloadCount,
      rating: rating ?? this.rating,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
