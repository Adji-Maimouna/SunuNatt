<?php
require_once __DIR__ . '/../controllers/TransactionController.php';

$requestMethod = $_SERVER['REQUEST_METHOD'];
$requestUri = $_SERVER['REQUEST_URI'];

// Extraire le chemin
$path = parse_url($requestUri, PHP_URL_PATH);
$path = str_replace('/sununatt_backend/api/transactions.php', '', $path);
$path = trim($path, '/');

$controller = new TransactionController();

// Router les requêtes
switch ($requestMethod) {
    case 'POST':
        if ($path === '' || $path === 'create') {
            // Créer une transaction
            $controller->create();
        } else {
            http_response_code(404);
            echo json_encode(['success' => false, 'message' => 'Endpoint non trouvé']);
        }
        break;
        
    case 'GET':
        if (preg_match('/^tontine\/(\d+)$/', $path, $matches)) {
            // Transactions d'une tontine
            $controller->getByTontine($matches[1]);
        } elseif (preg_match('/^user\/(\d+)$/', $path, $matches)) {
            // Transactions d'un utilisateur
            $controller->getByUser($matches[1]);
        } elseif (preg_match('/^tontine\/(\d+)\/total$/', $path, $matches)) {
            // Total des contributions
            $controller->getTotalContributions($matches[1]);
        } else {
            http_response_code(404);
            echo json_encode(['success' => false, 'message' => 'Endpoint non trouvé']);
        }
        break;
        
    default:
        http_response_code(405);
        echo json_encode(['success' => false, 'message' => 'Méthode non autorisée']);
        break;
}
?>
