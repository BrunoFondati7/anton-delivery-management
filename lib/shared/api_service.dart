import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String _baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://forrajeria-anton-backend.onrender.com/api',
  );

  static const String _emailJsServiceId = String.fromEnvironment('EMAILJS_SERVICE_ID');
  static const String _emailJsTemplateId = String.fromEnvironment('EMAILJS_TEMPLATE_ID');
  static const String _emailJsPublicKey = String.fromEnvironment('EMAILJS_PUBLIC_KEY');
  static const String _emailJsPrivateKey = String.fromEnvironment('EMAILJS_PRIVATE_KEY');

  static Future obtenerProductosPorFamilia(String familia) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/productos/familia/$familia'),
        headers: {'Content-Type': 'application/json'},
      );
      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
      return [];
    } catch (e) {
      debugPrint('Error familia $familia: $e');
      return [];
    }
  }

  static Future importarDbf(Uint8List fileBytes, String fileName) async {
    try {
      var request = http.MultipartRequest('POST', Uri.parse('$_baseUrl/productos/importar'));
      request.files.add(http.MultipartFile.fromBytes('file', fileBytes, filename: fileName));
      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);
      if (response.statusCode == 200) {
        return response.body;
      }
      return 'Error en el servidor (${response.statusCode}): ${response.body}';
    } catch (e) {
      return 'Error de conexión: $e';
    }
  }

  static Future buscarProductos(String termino) async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/productos/buscar?termino=$termino'));
      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
      return [];
    } catch (e) {
      debugPrint('Error buscador: $e');
      return [];
    }
  }

  static Future obtenerMaestroAdmin() async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/productos/admin'));
      if (response.statusCode == 200) return json.decode(response.body);
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future cambiarEstadoProducto(String codigo, bool activo) async {
    try {
      final response = await http.patch(
        Uri.parse('$_baseUrl/productos/$codigo/estado?activo=$activo'),
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  static Future login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'email': email.trim(), 'password': password}),
      );
      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
      return null;
    } catch (e) {
      debugPrint('Error login: $e');
      return null;
    }
  }

  static Future registrar(String nombre, String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/auth/registro'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'nombre': nombre.trim(),
          'email': email.trim(),
          'password': password,
        }),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        return json.decode(response.body);
      }
      return null;
    } catch (e) {
      debugPrint('Error registro: $e');
      return null;
    }
  }

  static Future completarPerfil({
    required String email,
    required String telefono,
    required String direccion,
    required String ciudad,
    required String codigoPostal,
    required String fotoPerfil,
    String? password,
  }) async {
    try {
      final payload = {
        'email': email.trim(),
        'telefono': telefono.trim(),
        'direccion': direccion.trim(),
        'ciudad': ciudad.trim(),
        'codigoPostal': codigoPostal.trim(),
        'fotoPerfil': fotoPerfil.trim(),
        'password': (password != null && password.trim().isNotEmpty) ? password.trim() : '********',
      };
      final response = await http.put(
        Uri.parse('$_baseUrl/auth/completar-perfil'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(payload),
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error completar perfil: $e');
      return false;
    }
  }

  static Future despacharPedidoAJava(Map<String, dynamic> pedidoPayload) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/pedidos/confirmar'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(pedidoPayload),
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      debugPrint('Error despachar pedido: $e');
      return false;
    }
  }

  static Future obtenerHistorialPedidos() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final telefono = prefs.getString('user_phone') ??
          prefs.getString('perfil_telefono') ??
          prefs.getString('telefono') ??
          '';
      if (telefono.trim().isEmpty) return [];
      final response = await http.get(
        Uri.parse('$_baseUrl/pedidos/historial?telefono=${telefono.trim()}'),
      );
      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
      return [];
    } catch (e) {
      debugPrint('Error historial: $e');
      return [];
    }
  }

  static Future solicitarClaveProvisoria(String email) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/auth/recuperar-password'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'email': email.trim()}),
      );
      if (response.statusCode == 200) {
        final datosBack = json.decode(response.body);
        final emailJsResponse = await http.post(
          Uri.parse('https://api.emailjs.com/api/v1.0/email/send'),
          headers: {'Content-Type': 'application/json'},
          body: json.encode({
            'service_id': _emailJsServiceId,
            'template_id': _emailJsTemplateId,
            'user_id': _emailJsPublicKey,
            'accessToken': _emailJsPrivateKey,
            'template_params': {
              'to_email': email.trim(),
              'nombre': datosBack['nombre'],
              'nueva_clave': datosBack['clave_provisoria'],
            },
          }),
        );
        if (emailJsResponse.statusCode == 200) return datosBack;
      }
      return null;
    } catch (e) {
      debugPrint('Error recuperación: $e');
      return null;
    }
  }
}