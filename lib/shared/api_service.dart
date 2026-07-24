import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  // 🛡️ ENTORNO INYECTADO: Leemos las llaves directo desde el compilador de Flutter
  static const String _baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://forrajeria-anton-backend.onrender.com/api',
  );

  static const String _emailJsServiceId = String.fromEnvironment('EMAILJS_SERVICE_ID');
  static const String _emailJsTemplateId = String.fromEnvironment('EMAILJS_TEMPLATE_ID');
  static const String _emailJsPublicKey = String.fromEnvironment('EMAILJS_PUBLIC_KEY');
  static const String _emailJsPrivateKey = String.fromEnvironment('EMAILJS_PRIVATE_KEY');

  // Conecta las tarjetas del cliente con tu ProductoController en Java
  static Future<List<dynamic>> obtenerProductosPorFamilia(String familia) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/productos/familia/$familia'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        return json.decode(response.body) as List<dynamic>;
      } else {
        print('Error en servidor al traer familia $familia: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      print('Error de conexión al buscar familia $familia: $e');
      return [];
    }
  }

  /// 📦 ENVÍO MASIVO REAL: Sube los bytes del archivo DBF seleccionados al backend
  static Future<String> importarDbf(Uint8List fileBytes, String fileName) async {
    try {
      var request = http.MultipartRequest(
          'POST', Uri.parse('$_baseUrl/productos/importar'));

      request.files.add(
        http.MultipartFile.fromBytes(
          'file',
          fileBytes,
          filename: fileName,
        ),
      );

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        return response.body;
      } else {
        return 'Error en el servidor (${response.statusCode}): ${response.body}';
      }
    } catch (e) {
      return 'Error de conexión: No se pudo enviar el archivo al backend. Detalle: $e';
    }
  }

  // Busca artículos usando el buscador en tiempo real de la barra del cliente
  static Future<List<dynamic>> buscarProductos(String termino) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/productos/buscar?termino=$termino'),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Error al buscar productos');
      }
    } catch (e) {
      print('Error de conexión en buscador: $e');
      return [];
    }
  }

  // Trae TODO el maestro (activos y dados de baja) para el Panel Admin
  static Future<List<dynamic>> obtenerMaestroAdmin() async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/productos/admin'));
      if (response.statusCode == 200) return json.decode(response.body);
      return [];
    } catch (e) {
      return [];
    }
  }

  // Cambia el estado de un producto (Baja lógica)
  static Future<bool> cambiarEstadoProducto(String codigo, bool activo) async {
    try {
      final response = await http.patch(
        Uri.parse('$_baseUrl/productos/$codigo/estado?activo=$activo'),
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // Petición para loguear un usuario existente
  static Future<Map<String, dynamic>?> login(String email, String password) async {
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
      print('Error en login: $e');
      return null;
    }
  }

  // Petición para registrar las credenciales iniciales (Etapa 3)
  static Future<Map<String, dynamic>?> registrar(String nombre, String email, String password) async {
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
        return json.decode(response.body) as Map<String, dynamic>;
      }

      print('Error en servidor: ${response.statusCode} - ${response.body}');
      return null;
    } catch (e) {
      print('Error de conexión en registro: $e');
      return null;
    }
  }

  // Sincroniza el perfil con tu nuevo AuthController de Java
  static Future<bool> completarPerfil({
    required String email,
    required String telefono,
    required String direccion,
    required String ciudad,
    required String codigoPostal,
    required String fotoPerfil,
    String? password,
  }) async {
    try {
      final Map<String, dynamic> payload = {
        'email': email.trim(),
        'telefono': telefono.trim(),
        'direccion': direccion.trim(),
        'ciudad': ciudad.trim(),
        'codigoPostal': codigoPostal.trim(),
        'fotoPerfil': fotoPerfil.trim(),
        'password': (password != null && password.trim().isNotEmpty) ? password.trim() : "********",
      };

      final response = await http.put(
        Uri.parse('$_baseUrl/auth/completar-perfil'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(payload),
      );

      if (response.statusCode == 200) {
        print("¡Perfil y contraseña actualizados con éxito en PostgreSQL! 💾🟢");
        return true;
      } else {
        print("Error en completar-perfil [${response.statusCode}]: ${response.body}");
        return false;
      }
    } catch (e) {
      print('Error de conexión al completar perfil: $e');
      return false;
    }
  }

  // Despacha la estructura del ticket completo hacia tu endpoint en Spring Boot para mandar a Telegram
  static Future<bool> despacharPedidoAJava(Map<String, dynamic> pedidoPayload) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/pedidos/confirmar'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(pedidoPayload),
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Error de red al despachar pedido a Telegram: $e');
      return false;
    }
  }

  // Pide el historial filtrando por el teléfono privado del usuario activo
  static Future<List<dynamic>> obtenerHistorialPedidos() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      String telefono = prefs.getString('user_phone') ?? prefs.getString('perfil_telefono') ?? '';

      if (telefono.isEmpty) {
        print('Error local: No se detectó un teléfono activo en la sesión para pedir el historial.');
        return [];
      }

      final response = await http.get(
        Uri.parse('$_baseUrl/pedidos/historial?telefono=${telefono.trim()}'),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body) as List<dynamic>;
      } else {
        print('Error en servidor al traer historial para el tel $telefono: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      print('Error de red al buscar el historial privado: $e');
      return [];
    }
  }

  // CIRCUITO DE RECUPERACIÓN SEGURO Y PROTEGIDO CON VARIABLES DE ENTORNO
  static Future<Map<String, dynamic>?> solicitarClaveProvisoria(String email) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/auth/recuperar-password'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'email': email.trim()}),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> datosBack = json.decode(response.body);

        // 🛡️ LLAMADA BLINDADA: Ahora lee las constantes del compilador sin exponer strings privados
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

        if (emailJsResponse.statusCode == 200) {
          print("¡Email de recuperación despachado con éxito por EmailJS!");
          return datosBack;
        } else {
          print("🚨 ALERTA: El backend anduvo JOYAS pero EmailJS rechazó el envío.");
          return null;
        }
      }
      return null;
    } catch (e) {
      print("Error de conexión en circuito de recuperación: $e");
      return null;
    }
  }
}