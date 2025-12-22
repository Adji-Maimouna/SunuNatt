<?php
require_once __DIR__ . '/../controllers/TontineController.php';

$requestMethod = $_SERVER['REQUEST_METHOD'];
$requestUri = $_SERVER['REQUEST_URI'];

// Extraire le chemin
$path = parse_url($requestUri, PHP_URL_PATH);
$path = str_replace('/sununatt_backend/api/tontines.php', '', $path);
$path = trim($path, '/');

$controller = new TontineController();

// Router les requêtes
switch ($requestMethod) {
    case 'POST':
        if ($path === '' || $path === 'create') {
            // Créer une tontine
            $controller->create();
        } elseif (preg_match('/^(\d+)\/members$/', $path, $matches)) {
            // Ajouter un membre
            $controller->addMember($matches[1]);
        } elseif ($path === 'join') {
            // Rejoindre une tontine via code
            $controller->joinByCode();
        } elseif ($path === 'invite-phone') {
            // Envoyer une invitation par téléphone
            $controller->sendInvitePhone();
        } elseif (preg_match('/^(\d+)\/run-draw$/', $path, $matches)) {
            // Exécuter un tirage
            $controller->runDraw($matches[1]);
        } else {
            http_response_code(404);
            echo json_encode(['success' => false, 'message' => 'Endpoint non trouvé']);
        }
        break;
        
    case 'GET':
        if (preg_match('/^user\/(\d+)$/', $path, $matches)) {
            // Tontines d'un utilisateur
            $controller->getUserTontines($matches[1]);
        } elseif (preg_match('/^(\d+)$/', $path, $matches)) {
            // Détails d'une tontine
            $controller->getDetails($matches[1]);
        } elseif (preg_match('/^(\d+)\/members$/', $path, $matches)) {
            // Membres d'une tontine
            $controller->getMembers($matches[1]);
        } else {
            http_response_code(404);
            echo json_encode(['success' => false, 'message' => 'Endpoint non trouvé']);
        }
        break;
        
    case 'PUT':
        if (preg_match('/^(\d+)$/', $path, $matches)) {
            // Mettre à jour une tontine
            $controller->update($matches[1]);
        } else {
            http_response_code(404);
            echo json_encode(['success' => false, 'message' => 'Endpoint non trouvé']);
        }
        break;
        
    case 'DELETE':
        if (preg_match('/^(\d+)$/', $path, $matches)) {
            // Supprimer une tontine
            $controller->delete($matches[1]);
        } elseif (preg_match('/^(\d+)\/members\/(\d+)$/', $path, $matches)) {
            // Retirer un membre
            $controller->removeMember($matches[1], $matches[2]);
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
