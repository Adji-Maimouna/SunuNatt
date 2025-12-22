class PhoneValidator {
  /// Normalise un numéro de téléphone sénégalais
  /// Accepte: 771234567, +221771234567, +221 77 123 45 67, etc.
  /// Retourne: +221771234567 (format standard)
  static String? normalize(String phone) {
    if (phone.isEmpty) return null;

    // Enlever tous les espaces, tirets, parenthèses
    String cleaned = phone.replaceAll(RegExp(r'[\s\-\(\)]'), '');

    // Enlever le + au début si présent
    if (cleaned.startsWith('+')) {
      cleaned = cleaned.substring(1);
    }

    // Si commence par 221, c'est déjà avec l'indicatif
    if (cleaned.startsWith('221')) {
      cleaned = cleaned.substring(3); // Enlever 221
    }

    // Maintenant cleaned devrait être juste les 9 chiffres
    // Valider que c'est bien 9 chiffres
    if (!RegExp(r'^\d{9}$').hasMatch(cleaned)) {
      return null; // Invalide
    }

    // Retourner au format standard
    return '+221$cleaned';
  }

  /// Valide qu'un numéro est correct
  static bool isValid(String phone) {
    return normalize(phone) != null;
  }

  /// Formate pour l'affichage (avec espaces)
  /// +221771234567 -> +221 77 123 45 67
  static String format(String phone) {
    final normalized = normalize(phone);
    if (normalized == null) return phone;

    // +221771234567 -> +221 77 123 45 67
    return '${normalized.substring(0, 4)} ${normalized.substring(4, 6)} ${normalized.substring(6, 9)} ${normalized.substring(9, 11)} ${normalized.substring(11)}';
  }
}
