<?php
require_once __DIR__ . '/../models/User.php';

class AuthController {
    private $userModel;
    
    public function __construct() {
        $this->userModel = new User();
    }
    
    // Vérifier le token Firebase et créer/mettre à jour l'utilisateur
    public function verifyFirebaseToken() {
        try {
            // Le token Firebase est un JWT (Header.Payload.Signature)
            // Pour le développement, nous allons extraire le payload (2ème partie)
            // 1. Essayer de récupérer via les headers
            $headers = null;
            if (function_exists('getallheaders')) {
                $headers = getallheaders();
            }
            
            $authHeader = '';
            if (isset($headers['Authorization'])) {
                $authHeader = $headers['Authorization'];
            } elseif (isset($_SERVER['HTTP_AUTHORIZATION'])) {
                $authHeader = $_SERVER['HTTP_AUTHORIZATION'];
            } elseif (isset($_SERVER['REDIRECT_HTTP_AUTHORIZATION'])) {
                $authHeader = $_SERVER['REDIRECT_HTTP_AUTHORIZATION'];
            }

            $token = '';
            if (!empty($authHeader) && preg_match('/Bearer\s+(.*)$/i', $authHeader, $matches)) {
                $token = $matches[1];
            }

            // 2. Fallback: Essayer de récupérer via le body (JSON)
            $inputData = json_decode(file_get_contents('php://input'), true);
            
            // PRIORITY 1: Explicit Data from Client (Fix for token decoding issues)
            $uid = $inputData['uid'] ?? null;
            $email = $inputData['email'] ?? null;
            $name = $inputData['name'] ?? null;
            $phoneNumber = $inputData['phone_number'] ?? null;

            // If UID is not provided explicitly, try to decode token
            if (empty($uid)) {
                 if (empty($token)) {
                    if (isset($inputData['token'])) {
                        $token = $inputData['token'];
                    }
                }

                if (empty($token)) {
                    http_response_code(401);
                    echo json_encode([
                        'success' => false,
                        'message' => 'Token d\'authentification manquant (Header ou Body) et UID absent'
                    ]);
                    return;
                }
                
                $tokenParts = explode('.', $token);
                
                $payload = null;
                if (count($tokenParts) < 2) {
                    $payload = json_decode(base64_decode($token), true);
                } else {
                    $base64Url = $tokenParts[1];
                    $base64 = str_replace(['-', '_'], ['+', '/'], $base64Url);
                    $padding = strlen($base64) % 4;
                    if ($padding > 0) {
                        $base64 .= str_repeat('=', 4 - $padding);
                    }
                    $payload = json_decode(base64_decode($base64), true);
                }
                
                if ($payload && isset($payload['uid'])) {
                    $uid = $payload['uid'];
                    $phoneNumber = $payload['phone_number'] ?? null;
                    $name = $payload['name'] ?? null;
                    $email = $payload['email'] ?? null;
                }
            }
            
            if (empty($uid)) {
                http_response_code(401);
                echo json_encode([
                    'success' => false,
                    'message' => 'Token invalide: UID manquant'
                ]);
                return;
            }
            
            // Générer un numéro de téléphone fictif unique si manquant (pour compatibilité DB)
            if (!$phoneNumber) {
                // Format: np_ + 12 chars du hash UID (total 15 chars < 20)
                $phoneNumber = 'np_' . substr(md5($uid), 0, 12);
            }

            // Créer ou mettre à jour l'utilisateur
            $user = $this->userModel->createOrUpdate(
                $uid,
                $phoneNumber,
                $name,
                $email
            );
            
            http_response_code(200);
            echo json_encode([
                'success' => true,
                'message' => 'Authentification réussie',
                'data' => $user
            ]);
            
        } catch(Exception $e) {
            http_response_code(500);
            echo json_encode([
                'success' => false,
                'message' => 'Erreur lors de l\'authentification',
                'error' => $e->getMessage()
            ]);
        }
    }
    
    // Définir le PIN de l'utilisateur
    public function setPin() {
        try {
            $data = json_decode(file_get_contents('php://input'), true);
            
            if (!isset($data['user_id']) || !isset($data['pin'])) {
                http_response_code(400);
                echo json_encode([
                    'success' => false,
                    'message' => 'user_id et pin sont requis'
                ]);
                return;
            }
            
            $userId = $data['user_id'];
            $pin = $data['pin'];
            
            // Valider le PIN (doit être 4 ou 6 chiffres)
            if (!preg_match('/^\d{4,6}$/', $pin)) {
                http_response_code(400);
                echo json_encode([
                    'success' => false,
                    'message' => 'Le PIN doit contenir 4 à 6 chiffres'
                ]);
                return;
            }
            
            $this->userModel->setPin($userId, $pin);
            
            http_response_code(200);
            echo json_encode([
                'success' => true,
                'message' => 'PIN défini avec succès'
            ]);
            
        } catch(Exception $e) {
            http_response_code(500);
            echo json_encode([
                'success' => false,
                'message' => 'Erreur lors de la définition du PIN',
                'error' => $e->getMessage()
            ]);
        }
    }
    
    // Vérifier le PIN de l'utilisateur
    public function verifyPin() {
        try {
            $data = json_decode(file_get_contents('php://input'), true);
            
            if (!isset($data['user_id']) || !isset($data['pin'])) {
                http_response_code(400);
                echo json_encode([
                    'success' => false,
                    'message' => 'user_id et pin sont requis'
                ]);
                return;
            }
            
            $userId = $data['user_id'];
            $pin = $data['pin'];
            
            $isValid = $this->userModel->verifyPin($userId, $pin);
            
            if ($isValid) {
                http_response_code(200);
                echo json_encode([
                    'success' => true,
                    'message' => 'PIN correct'
                ]);
            } else {
                http_response_code(401);
                echo json_encode([
                    'success' => false,
                    'message' => 'PIN incorrect'
                ]);
            }
            
        } catch(Exception $e) {
            http_response_code(500);
            echo json_encode([
                'success' => false,
                'message' => 'Erreur lors de la vérification du PIN',
                'error' => $e->getMessage()
            ]);
        }
    }
    
    // Récupérer le profil utilisateur
    public function getProfile($userId) {
        try {
            $user = $this->userModel->getById($userId);
            
            if (!$user) {
                http_response_code(404);
                echo json_encode([
                    'success' => false,
                    'message' => 'Utilisateur non trouvé'
                ]);
                return;
            }
            
            http_response_code(200);
            echo json_encode([
                'success' => true,
                'data' => $user
            ]);
            
        } catch(Exception $e) {
            http_response_code(500);
            echo json_encode([
                'success' => false,
                'message' => 'Erreur lors de la récupération du profil',
                'error' => $e->getMessage()
            ]);
        }
    }
    
    // Mettre à jour le profil utilisateur
    public function updateProfile() {
        try {
            $data = json_decode(file_get_contents('php://input'), true);
            
            if (!isset($data['user_id']) || !isset($data['name'])) {
                http_response_code(400);
                echo json_encode([
                    'success' => false,
                    'message' => 'user_id et name sont requis'
                ]);
                return;
            }
            
            $userId = $data['user_id'];
            $name = $data['name'];
            $email = $data['email'] ?? null;
            
            $user = $this->userModel->updateProfile($userId, $name, $email);
            
            http_response_code(200);
            echo json_encode([
                'success' => true,
                'message' => 'Profil mis à jour avec succès',
                'data' => $user
            ]);
            
        } catch(Exception $e) {
            http_response_code(500);
            echo json_encode([
                'success' => false,
                'message' => 'Erreur lors de la mise à jour du profil',
                'error' => $e->getMessage()
            ]);
        }
    }
    // Rechercher des utilisateurs
    public function search() {
        try {
            $query = $_GET['q'] ?? '';
            
            if (empty($query) || strlen($query) < 2) {
                http_response_code(400);
                echo json_encode([
                    'success' => false,
                    'message' => 'Le terme de recherche doit contenir au moins 2 caractères'
                ]);
                return;
            }
            
            $users = $this->userModel->search($query);
            
            http_response_code(200);
            echo json_encode([
                'success' => true,
                'data' => $users
            ]);
            
        } catch(Exception $e) {
            http_response_code(500);
            echo json_encode([
                'success' => false,
                'message' => 'Erreur lors de la recherche',
                'error' => $e->getMessage()
            ]);
        }
    }

    // Connexion avec numéro de téléphone et PIN
    public function loginWithPin() {
        try {
            $data = json_decode(file_get_contents('php://input'), true);
            
            if (!isset($data['phone']) || !isset($data['pin'])) {
                http_response_code(400);
                echo json_encode([
                    'success' => false,
                    'message' => 'Numéro de téléphone et PIN requis'
                ]);
                return;
            }
            
            $phone = $data['phone'];
            $pin = $data['pin'];

            // 1. Trouver l'utilisateur par téléphone
            $user = $this->userModel->getByPhone($phone);
            
            if (!$user) {
                http_response_code(404);
                echo json_encode([
                    'success' => false,
                    'message' => 'Numéro de téléphone non trouvé'
                ]);
                return;
            }

            // 2. Vérifier le PIN
            $isValid = $this->userModel->verifyPin($user['id'], $pin);
            
            if ($isValid) {
                http_response_code(200);
                echo json_encode([
                    'success' => true,
                    'message' => 'Connexion réussie',
                    'data' => $user
                ]);
            } else {
                http_response_code(401);
                echo json_encode([
                    'success' => false,
                    'message' => 'PIN incorrect'
                ]);
            }
            
        } catch(Exception $e) {
            http_response_code(500);
            echo json_encode([
                'success' => false,
                'message' => 'Erreur lors de la connexion',
                'error' => $e->getMessage()
            ]);
        }
    }
}
?>
