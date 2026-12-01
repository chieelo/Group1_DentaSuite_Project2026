class TreatmentHistory {
  final String tId;
  final String pId;
  final int? toothNo;
  final String procedure;
  final String description;
  final String date;
  final String status;

  const TreatmentHistory({
    required this.tId,
    required this.pId,
    this.toothNo,
    required this.procedure,
    required this.description,
    required this.date,
    required this.status,
  });

  factory TreatmentHistory.fromJson(Map<String, dynamic> json) {
    return TreatmentHistory(
      tId: _readId(json),

      pId: json['p_id']?.toString() ?? '',

      toothNo: json['tooth_no'] == null
          ? null
          : int.tryParse(json['tooth_no'].toString()),

      procedure: json['procedure_name']?.toString() ?? '',

      description:
          json['description']?.toString() ?? json['notes']?.toString() ?? '',

      date: json['treatment_date']?.toString() ?? '',

      status: json['status']?.toString() ?? 'Planned',
    );
  }
  
  static String _readId(Map<String, dynamic> json) {
    const possibleKeys = ['t_id', 'id', 'treatment_id', 'th_id', 'tId'];

    for (final key in possibleKeys) {
      final value = json[key]?.toString().trim() ?? '';

      if (value.isNotEmpty && value.toLowerCase() != 'null') {
        return value;
      }
    }

    return '';
  }

  Map<String, dynamic> toJson() {
    return {
      't_id': tId,
      'p_id': pId,
      'tooth_no': toothNo,
      'procedure_name': procedure,
      'description': description,
      'treatment_date': date,
      'status': status,
    };
  }
}
