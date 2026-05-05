import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/custom_form.dart';

/// Excepción personalizada para errores del servicio de formularios.
class FormServiceException implements Exception {
  final String message;
  final int? statusCode;

  const FormServiceException(this.message, {this.statusCode});

  @override
  String toString() => 'FormServiceException: $message (HTTP $statusCode)';
}

/// Servicio que maneja todas las comunicaciones con la API de Laravel.
class FormService {
  // URL base de la API - ajustar según el entorno
  static const String _baseUrl =
      'http://10.0.0.199/dynamic-forms-backend/public/api/v1';

  // Slug del formulario a cargar (podría venir como parámetro)
  static const String _formSlug = 'inspeccion-tecnica';

  static const Duration _timeout = Duration(seconds: 15);

  /// Obtiene el esquema completo de un formulario por su slug.
  /// Lanza [FormServiceException] si ocurre algún error de red o de la API.
  Future<CustomForm> fetchForm({String slug = _formSlug}) async {
    final uri = Uri.parse('$_baseUrl/forms/$slug');

    try {
      final response = await http
          .get(
            uri,
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
          )
          .timeout(_timeout);

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonBody = json.decode(response.body);
        return CustomForm.fromJson(jsonBody);
      } else if (response.statusCode == 404) {
        throw FormServiceException(
          'Formulario "$slug" no encontrado en el servidor.',
          statusCode: response.statusCode,
        );
      } else {
        throw FormServiceException(
          'El servidor respondió con un error inesperado.',
          statusCode: response.statusCode,
        );
      }
    } on FormServiceException {
      rethrow;
    } catch (e) {
      throw FormServiceException(
        'No se pudo conectar al servidor. Verifica tu conexión de red.\n\nDetalle: $e',
      );
    }
  }

  /// Envía los datos del formulario al servidor como multipart/form-data.
  /// Retorna true si el envío fue exitoso.
  Future<bool> submitForm({
    required String formSlug,
    required Map<String, dynamic> formValues,
  }) async {
    final uri = Uri.parse('$_baseUrl/forms/$formSlug/submissions');

    try {
      final request = http.MultipartRequest('POST', uri);
      request.headers['Accept'] = 'application/json';

      for (final entry in formValues.entries) {
        final value = entry.value;
        if (value == null) continue;

        if (value is String) {
          // Verificar si es una ruta de archivo
          if (value.startsWith('/') || value.contains('\\') || value.endsWith('.jpg') || value.endsWith('.png')) {
            request.files.add(await http.MultipartFile.fromPath(entry.key, value));
          } else {
            request.fields[entry.key] = value;
          }
        } else {
          request.fields[entry.key] = value.toString();
        }
      }

      final streamedResponse = await request.send().timeout(_timeout);
      return streamedResponse.statusCode == 200 ||
          streamedResponse.statusCode == 201;
    } catch (e) {
      throw FormServiceException('Error al enviar el formulario: $e');
    }
  }
}
