<?php
require_once __DIR__ . '/../controllers/AuthController.php';

// Router principal pour l'API d'authentification
$requestMethod = $_SERVER['REQUEST_METHOD'];
$requestUri = $_SERVER['REQUEST_URI'];

// Extraire le chemin de l'URI
$path = parse_url($requestUri, PHP_URL_PATH);
$path = str_replace('/sununatt_backend/api/auth.php', '', $path);
$path = trim($path, '/');

$controller = new AuthController();

// Router les requêtes
switch ($requestMethod) {
    case 'POST':
        if ($path === 'verify-token' || $path === '') {
            $controller->verifyFirebaseToken();
        } elseif ($path === 'set-pin') {
            $controller->setPin();
        } elseif ($path === 'verify-pin') {
            $controller->verifyPin();
        } elseif ($path === 'update-profile') {
            $controller->updateProfile();
        } elseif ($path === 'login') {
            $controller->loginWithPin();
        } else {
            http_response_code(404);
            echo json_encode([
                'success' => false,
                'message' => 'Endpoint non trouvé'
            ]);
        }
        break;
        
    case 'GET':
        // Extraire l'ID utilisateur de l'URL (ex: /profile/123)
        if (preg_match('/^profile\/(\d+)$/', $path, $matches)) {
            $controller->getProfile($matches[1]);
        } elseif ($path === 'search') {
            $controller->search();
        } else {
            http_response_code(404);
            echo json_encode([
                'success' => false,
                'message' => 'Endpoint non trouvé'
            ]);
        }
        break;
        
    default:
        http_response_code(405);
        echo json_encode([
            'success' => false,
            'message' => 'Méthode non autorisée'
        ]);
        break;
}
?>
