/// URL de base de l'API backend (même que le frontend web).
/// Sur émulateur Android utiliser 10.0.2.2 au lieu de localhost.
/// En production, remplacer par l'URL réelle du serveur.
const String apiBaseUrl = 'http://192.168.1.124:8080';
const String apiUrl = '$apiBaseUrl/api';

/// Retourne l'URL complète pour afficher une image (annonce, etc.).
/// Si [path] est null/vide ou déjà une URL absolue, retourne tel quel ou ''.
String imageUrlFor(String? path) {
  if (path == null || path.isEmpty) return '';
  if (path.startsWith('http://') || path.startsWith('https://')) return path;
  final base = apiBaseUrl.endsWith('/') ? apiBaseUrl : '$apiBaseUrl/';
  final p = path.startsWith('/') ? path.substring(1) : path;
  return '$base$p';
}
