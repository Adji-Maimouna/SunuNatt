<?php
// Configuration de la base de données
define('DB_HOST', 'localhost');
define('DB_USER', 'root');
define('DB_PASS', ''); // Par défaut XAMPP n'a pas de mot de passe
define('DB_NAME', 'sununatt_ousmane_db');

// Configuration de l'API
define('API_VERSION', 'v1');
define('JWT_SECRET', 'votre_secret_jwt_ici_changez_moi'); // À changer en production

// Fuseau horaire
date_default_timezone_set('Africa/Dakar');

// Headers CORS
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');
header('Content-Type: application/json; charset=UTF-8');

// Gestion des requêtes OPTIONS (preflight)
if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit();
}
?>
