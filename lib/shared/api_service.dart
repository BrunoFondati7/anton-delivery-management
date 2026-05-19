import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart'; // 🚀 NUEVO: Para leer el teléfono del historial en caliente

class ApiService {
  // 📡 CONFIGURACIÓN DE ENTORNOS INTELIGENTE
  static String get _baseUrl {
    if (kDebugMode) {
      // 💻 MODO DESARROLLO: Cuando estás probando con el emulador en tu PC
      // Tip: Si probás con un celular físico en tu mismo Wi-Fi, acá ponés la IP de tu PC (ej: 'http://192.168.0.50:8081/api')
      return 'http://localhost:8081/api';
    } else {
      // 🚀 MODO PRODUCCIÓN: La URL definitiva cuando subas tu Spring Boot a la nube
      // Acá vas a clavar el dominio real de Render, Railway o tu servidor (ej: 'https://api.forrajeriaanton.com/api')
      return 'https://tu-servidor-en-la-nube.com/api';
    }
  }

  // 🚀 Conecta las tarjetas del cliente con tu ProductoController en Java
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
      // Ajustado para que pegue en /productos/importar que es tu ruta real en Java
      var request = http.MultipartRequest(
          'POST', Uri.parse('$_baseUrl/productos/importar'));

      // Estructura obligatoria para transferir bytes puros en entornos Web/Desktop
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
        body: json.encode({'email': email, 'password': password}),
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
          'nombre': nombre,
          'email': email,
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

  // Completa los datos logísticos de envío (Etapa 4)
  static Future<bool> completarPerfil(
      String email,
      String telefono,
      String direccion,
      String ciudad,
      String codigoPostal,
      String fotoPerfilBase64
      ) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/auth/completar-perfil'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'email': email,
          'telefono': telefono,
          'direccion': direccion,
          'ciudad': ciudad,
          'codigoPostal': codigoPostal,
          'fotoPerfil': fotoPerfilBase64,
        }),
      );
      return response.statusCode == 200;
    } catch (e) {
      print('Error al completar perfil: $e');
      return false;
    }
  }

  // 🚀 Despacha la estructura del ticket completo hacia tu endpoint en Spring Boot para mandar a Telegram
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

  // 🚀 CORREGIDO: Pide el historial filtrando por el teléfono privado del usuario activo
  static Future<List<dynamic>> obtenerHistorialPedidos() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Buscamos la coincidencia de llaves que dejamos establecida en tu AuthPage
      String telefono = prefs.getString('user_phone') ?? prefs.getString('perfil_telefono') ?? '';

      if (telefono.isEmpty) {
        print('Error local: No se detectó un teléfono activo en la sesión para pedir el historial.');
        return [];
      }

      // Enlazamos el parámetro queryString exacto que espera tu PedidoController en Java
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
}