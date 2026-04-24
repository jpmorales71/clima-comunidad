import 'dart:convert';
import 'package:http/http.dart' as http;

class FavoritosApiService {
  // Emulador Android
  //final String baseUrl = 'http://10.0.2.2:3000';
  final String baseUrl = 'https://api-favoritos.onrender.com'; // ← único cambio
  Future<List<dynamic>> getFavoritos() async {
    final response = await http.get(Uri.parse('$baseUrl/favoritos'));

    if (response.statusCode == 200) {
      return List<dynamic>.from(jsonDecode(response.body));
    } else {
      throw Exception('Error al obtener favoritos: ${response.body}');
    }
  }

  Future<void> saveFavorito(String ciudad) async {
    final response = await http.post(
      Uri.parse('$baseUrl/favoritos'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'ciudad': ciudad}),
    );

    if (response.statusCode != 201) {
      throw Exception('Error al guardar favorito: ${response.body}');
    }
  }

  Future<void> deleteFavorito(int id) async {
    final response = await http.delete(Uri.parse('$baseUrl/favoritos/$id'));

    if (response.statusCode != 200) {
      throw Exception('Error al eliminar favorito: ${response.body}');
    }
  }
}