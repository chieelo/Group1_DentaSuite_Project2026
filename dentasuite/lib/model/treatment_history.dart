class TreatmentHistory {
  final String tId;
  final String pId;
  final String procedureId;
  final int? toothNo;
  final String description;
  final String date;
  final String status;

  const TreatmentHistory({
    required this.tId,
    required this.pId,
    required this.procedureId,
    this.toothNo,
    required this.description,
    required this.date,
    required this.status,
  });

  factory TreatmentHistory.fromJson(Map<String, dynamic> json) {
    return TreatmentHistory(
      tId: json['t_id']?.toString() ?? '',
      pId: json['p_id']?.toString() ?? '',
      procedureId: json['procedure_id']?.toString() ?? '',
      toothNo: json['tooth_no'] == null
          ? null
          : int.tryParse(json['tooth_no'].toString()),
      description: json['description']?.toString() ?? '',
      date: json['treatment_date']?.toString() ?? '',
      status: json['status']?.toString() ?? 'Planned',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      't_id': tId,
      'p_id': pId,
      'procedure_id': procedureId,
      'tooth_no': toothNo,
      'description': description,
      'treatment_date': date,
      'status': status,
    };
  }
}