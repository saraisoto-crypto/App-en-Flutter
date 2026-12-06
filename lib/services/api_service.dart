import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/product.dart';

/// Error de la API con mensaje legible y errores por campo (HTTP 422).
class ApiException implements Exception {
  final String message;
  final Map<String, String> fieldErrors;
  final int? statusCode;

  ApiException(this.message, {this.fieldErrors = const {}, this.statusCode});

  @override
  String toString() => message;
}

/// Acceso a la API REST: sesión (JWT), CRUD de productos, imágenes y estadísticas.
class ApiService {
  ApiService._();
  static final ApiService instance = ApiService._();

  static const _kUrl = 'api_base_url';
  static const _kToken = 'auth_token';
  static const _kUser = 'auth_user';
  static const _timeout = Duration(seconds: 10);

  /// Emulador Android: 10.0.2.2 apunta al localhost de la PC.
  static String get defaultBaseUrl =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android ? 'http://10.0.2.2:3000' : 'http://localhost:3000';

  String baseUrl = defaultBaseUrl;
  String? token;

  /// Usuario de la sesión (la UI escucha sus cambios).
  final user = ValueNotifier<AppUser?>(null);

  /// Aumenta cada vez que cambian los productos, para refrescar las pantallas.
  final dataVersion = ValueNotifier<int>(0);

  /// Se llama cuando la API responde 401 (sesión vencida).
  VoidCallback? onUnauthorized;

  bool get isLoggedIn => token != null;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    baseUrl = prefs.getString(_kUrl) ?? defaultBaseUrl;
    token = prefs.getString(_kToken);
    final raw = prefs.getString(_kUser);
    if (raw != null) user.value = AppUser.fromJson(jsonDecode(raw));
  }

  Future<void> setBaseUrl(String url) async {
    baseUrl = url.trim().replaceAll(RegExp(r'/+$'), '');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kUrl, baseUrl);
  }

  /// Convierte la ruta de una imagen en URL completa.
  String imageUrl(String path) {
    if (path.isEmpty) return '';
    if (path.startsWith('http')) return path;
    return '$baseUrl$path';
  }

  void notifyChanged() => dataVersion.value++;

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('$baseUrl/api$path').replace(queryParameters: query);

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Future<dynamic> _send(Future<http.Response> Function() request) async {
    http.Response res;
    try {
      res = await request().timeout(_timeout);
    } on TimeoutException {
      throw ApiException('El servidor tardó demasiado en responder.');
    } catch (_) {
      throw ApiException('No se pudo conectar con el servidor.\nRevisa que la API esté encendida.');
    }
    return _handle(res);
  }

  dynamic _handle(http.Response res) {
    final body = res.body.isEmpty ? null : jsonDecode(utf8.decode(res.bodyBytes));
    if (res.statusCode >= 200 && res.statusCode < 300) return body;

    final message = body is Map && body['message'] != null ? '${body['message']}' : 'Error ${res.statusCode}';
    if (res.statusCode == 401 && token != null) {
      _clearSession();
      onUnauthorized?.call();
    }
    final errors = <String, String>{};
    if (body is Map && body['errors'] is Map) {
      (body['errors'] as Map).forEach((k, v) => errors['$k'] = '$v');
    }
    throw ApiException(message, fieldErrors: errors, statusCode: res.statusCode);
  }

  // ---------------- Sesión ----------------

  Future<void> _saveSession(Map<String, dynamic> data) async {
    token = data['token'] as String;
    user.value = AppUser.fromJson(data['user']);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kToken, token!);
    await prefs.setString(_kUser, jsonEncode(user.value!.toJson()));
  }

  Future<void> _clearSession() async {
    token = null;
    user.value = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kToken);
    await prefs.remove(_kUser);
  }

  Future<AppUser> login(String email, String password) async {
    final data = await _send(() => http.post(_uri('/auth/login'),
        headers: _headers, body: jsonEncode({'email': email.trim(), 'password': password})));
    await _saveSession(data);
    return user.value!;
  }

  Future<AppUser> register(String name, String email, String password) async {
    final data = await _send(() => http.post(_uri('/auth/register'),
        headers: _headers, body: jsonEncode({'name': name.trim(), 'email': email.trim(), 'password': password})));
    await _saveSession(data);
    return user.value!;
  }

  /// Verifica que el token guardado siga siendo válido.
  Future<bool> restoreSession() async {
    if (token == null) return false;
    try {
      final data = await _send(() => http.get(_uri('/auth/me'), headers: _headers));
      user.value = AppUser.fromJson(data);
      return true;
    } on ApiException catch (e) {
      // Sin conexión: se mantiene la sesión guardada; con 401 ya se cerró.
      return e.statusCode == null && token != null;
    }
  }

  Future<void> logout() => _clearSession();

  // ---------------- CRUD ----------------

  /// READ: lista con búsqueda, filtro, orden y favoritos.
  Future<List<Product>> getProducts({String search = '', String? category, String sort = 'recent', bool favorites = false}) async {
    final data = await _send(() => http.get(
          _uri('/products', {
            if (search.isNotEmpty) 'search': search,
            if (category != null && category != 'Todos') 'category': category,
            'sort': sort,
            if (favorites) 'favorites': 'true',
          }),
          headers: _headers,
        ));
    return (data as List).map((e) => Product.fromJson(e)).toList();
  }

  /// READ: un producto.
  Future<Product> getProduct(String id) async =>
      Product.fromJson(await _send(() => http.get(_uri('/products/$id'), headers: _headers)));

  /// CREATE
  Future<Product> createProduct(Product p) async {
    final r = Product.fromJson(
        await _send(() => http.post(_uri('/products'), headers: _headers, body: jsonEncode(p.toJson()))));
    notifyChanged();
    return r;
  }

  /// UPDATE completo (PUT)
  Future<Product> updateProduct(Product p) async {
    final r = Product.fromJson(
        await _send(() => http.put(_uri('/products/${p.id}'), headers: _headers, body: jsonEncode(p.toJson()))));
    notifyChanged();
    return r;
  }

  /// UPDATE parcial (PATCH): stock o favorito.
  Future<Product> patchProduct(String id, Map<String, dynamic> changes) async {
    final r = Product.fromJson(
        await _send(() => http.patch(_uri('/products/$id'), headers: _headers, body: jsonEncode(changes))));
    notifyChanged();
    return r;
  }

  /// DELETE
  Future<void> deleteProduct(String id) async {
    await _send(() => http.delete(_uri('/products/$id'), headers: _headers));
    notifyChanged();
  }

  /// Sube una foto (multipart) y devuelve su ruta en el servidor.
  Future<String> uploadImage(Uint8List bytes, String filename) async {
    final req = http.MultipartRequest('POST', _uri('/upload'))
      ..headers['Authorization'] = 'Bearer $token'
      ..files.add(http.MultipartFile.fromBytes('image', bytes, filename: filename));
    http.Response res;
    try {
      res = await http.Response.fromStream(await req.send().timeout(const Duration(seconds: 30)));
    } catch (_) {
      throw ApiException('No se pudo subir la foto.');
    }
    return (_handle(res) as Map)['url'] as String;
  }

  // ---------------- Extras ----------------

  Future<InventoryStats> getStats() async =>
      InventoryStats.fromJson(await _send(() => http.get(_uri('/stats'), headers: _headers)));

  Future<void> resetData() async {
    await _send(() => http.post(_uri('/reset'), headers: _headers));
    notifyChanged();
  }

  /// Prueba la conexión y devuelve la latencia en milisegundos.
  Future<int> ping([String? url]) async {
    final sw = Stopwatch()..start();
    final root = (url ?? baseUrl).trim().replaceAll(RegExp(r'/+$'), '');
    try {
      final res = await http.get(Uri.parse('$root/api/health')).timeout(const Duration(seconds: 5));
      if (res.statusCode != 200) throw ApiException('Respuesta inesperada (${res.statusCode})');
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('Sin respuesta de $root');
    }
    return sw.elapsedMilliseconds;
  }
}
