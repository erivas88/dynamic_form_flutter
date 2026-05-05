import 'form_field_model.dart';

/// Modelo que representa el formulario completo devuelto por la API de Laravel.
class CustomForm {
  final int id;
  final String title;
  final String slug;
  final String? description;
  final List<FormFieldModel> fields;
  final DateTime? createdAt;

  const CustomForm({
    required this.id,
    required this.title,
    required this.slug,
    this.description,
    required this.fields,
    this.createdAt,
  });

  /// Construye un [CustomForm] desde el JSON raíz de la API.
  /// Soporta el envoltorio `{ data: {...} }` que usa Laravel API Resources.
  factory CustomForm.fromJson(Map<String, dynamic> json) {
    // Si la API devuelve { "data": { ... } } (Laravel API Resource)
    final payload = json.containsKey('data') ? json['data'] as Map<String, dynamic> : json;

    // Los campos pueden estar en 'fields' o 'form_fields'
    final rawFields = payload['fields'] ?? payload['form_fields'] ?? [];
    final List<FormFieldModel> fields = (rawFields as List)
        .map((f) => FormFieldModel.fromJson(f as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => a.order.compareTo(b.order));

    return CustomForm(
      id: payload['id'] as int? ?? 0,
      title: payload['title']?.toString() ?? '',
      slug: payload['slug']?.toString() ?? '',
      description: payload['description']?.toString(),
      fields: fields,
      createdAt: payload['created_at'] != null
          ? DateTime.tryParse(payload['created_at'].toString())
          : null,
    );
  }

  /// Convierte el modelo a JSON para depuración.
  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'slug': slug,
        'description': description,
        'fields': fields.map((f) => f.toJson()).toList(),
      };
}
