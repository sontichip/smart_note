import 'dart:convert';
import 'package:http/http.dart' as http;

class WeatherService {
  final String apiKey = '856822fd5e22613fcc41bc61d0597d77'; 

  Future<Map<String, dynamic>> fetchWeather(String city) async {
    try {
      final response = await http.get(Uri.parse(
          'https://api.openweathermap.org/data/2.5/weather?q=$city&appid=$apiKey&units=metric&lang=vi'));

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Không thể tải dữ liệu thời tiết');
      }
    } catch (e) {
      return {
        'main': {'temp': 25},
        'weather': [{'description': 'Nắng nhẹ', 'icon': '01d'}]
      };
    }
  }
}
