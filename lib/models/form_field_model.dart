/// Modelo que representa un campo individual del formulario dinámico.
/// Mapea directamente al JSON que devuelve la API de Laravel.
class FormFieldModel {
  final int id;
  final String label;
  final String name;
  final String type; // 'text', 'select', 'photo', 'signature'
  final bool required;
  final List<String> options; // Solo para tipo 'select'
  final int order;
  final String? placeholder;
  final String? helpText;

  const FormFieldModel({
    required this.id,
    required this.label,
    required this.name,
    required this.type,
    required this.required,
    required this.options,
    required this.order,
    this.placeholder,
    this.helpText,
  });

  /// Construye un [FormFieldModel] desde un mapa JSON de la API.
  factory FormFieldModel.fromJson(Map<String, dynamic> json) {
    // Las opciones pueden venir como lista de strings o lista de objetos {label, value}
    final rawOptions = json['options'];
    List<String> parsedOptions = [];

    if (rawOptions != null && rawOptions is List) {
      parsedOptions = rawOptions.map<String>((opt) {
        if (opt is String) return opt;
        if (opt is Map) return opt['label']?.toString() ?? opt['value']?.toString() ?? '';
        return opt.toString();
      }).where((s) => s.isNotEmpty).toList();
    }

    return FormFieldModel(
      id: json['id'] as int? ?? 0,
      label: json['label']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      type: json['type']?.toString() ?? 'text',
      required: json['required'] == true || json['required'] == 1,
      options: parsedOptions,
      order: json['order'] as int? ?? 0,
      placeholder: json['placeholder']?.toString(),
      helpText: json['help_text']?.toString(),
    );
  }

  /// Convierte el modelo de vuelta a JSON (útil para debug).
  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'name': name,
        'type': type,
        'required': required,
        'options': options,
        'order': order,
        'placeholder': placeholder,
        'help_text': helpText,
      };
}
