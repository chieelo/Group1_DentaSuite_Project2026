
class Procedure {
  final String procedureId;
  final String procedureName;
  final String description;
  final String status;

  const Procedure({
    required this.procedureId,
    required this.procedureName,
    required this.description,
    required this.status,
  });

  factory Procedure.fromJson(Map<String, dynamic> json) {
    return Procedure(
      procedureId: _readId(json),
      procedureName:
          json['procedure_name']?.toString() ??
          json['name']?.toString() ??
          '',
      description: json['description']?.toString() ?? '',
      status: json['status']?.toString() ?? 'Active',
    );
  }

  static String _readId(Map<String, dynamic> json) {
    const keys = [
      'procedure_id',
      'pr_id',
      'id',
      'procedureId',
    ];

    for (final key in keys) {
      final value = json[key]?.toString().trim() ?? '';

      if (value.isNotEmpty && value.toLowerCase() != 'null') {
        return value;
      }
    }

    return '';
  }

  Map<String, dynamic> toJson() {
    return {
      'procedure_name': procedureName,
      'description': description,
      'status': status,
    };
  }
}
