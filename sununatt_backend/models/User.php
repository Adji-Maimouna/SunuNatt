<?php
require_once __DIR__ . '/../config/database.php';

class User {
    private $db;
    
    public function __construct() {
        $this->db = new Database();
    }
    
    // Créer ou mettre à jour un utilisateur après authentification Firebase
    public function createOrUpdate($firebaseUid, $phoneNumber, $name = null, $email = null) {
        try {
            // Vérifier si l'utilisateur existe déjà
            $stmt = $this->db->query(
                "SELECT * FROM users WHERE firebase_uid = ?",
                [$firebaseUid]
            );
            
            $user = $stmt->fetch();
            
            if ($user) {
                // Mettre à jour l'utilisateur existant
                $this->db->query(
                    "UPDATE users SET phone_number = ?, name = COALESCE(?, name), email = COALESCE(?, email), updated_at = NOW() WHERE firebase_uid = ?",
                    [$phoneNumber, $name, $email, $firebaseUid]
                );
                
                return $this->getByFirebaseUid($firebaseUid);
            } else {
                // Créer un nouvel utilisateur
                $this->db->query(
                    "INSERT INTO users (firebase_uid, phone_number, name, email) VALUES (?, ?, ?, ?)",
                    [$firebaseUid, $phoneNumber, $name, $email]
                );
                
                return $this->getByFirebaseUid($firebaseUid);
            }
        } catch(Exception $e) {
            throw new Exception('Erreur lors de la création/mise à jour de l\'utilisateur: ' . $e->getMessage());
        }
    }
    
    // Récupérer un utilisateur par son UID Firebase
    public function getByFirebaseUid($firebaseUid) {
        try {
            $stmt = $this->db->query(
                "SELECT id, firebase_uid, phone_number, name, email, created_at, updated_at FROM users WHERE firebase_uid = ?",
                [$firebaseUid]
            );
            
            return $stmt->fetch();
        } catch(Exception $e) {
            throw new Exception('Erreur lors de la récupération de l\'utilisateur: ' . $e->getMessage());
        }
    }
    
    // Récupérer un utilisateur par son ID
    public function getById($userId) {
        try {
            $stmt = $this->db->query(
                "SELECT id, firebase_uid, phone_number, name, email, created_at, updated_at FROM users WHERE id = ?",
                [$userId]
            );
            
            return $stmt->fetch();
        } catch(Exception $e) {
            throw new Exception('Erreur lors de la récupération de l\'utilisateur: ' . $e->getMessage());
        }
    }
    
    // Mettre à jour le profil utilisateur
    public function updateProfile($userId, $name, $email) {
        try {
            $this->db->query(
                "UPDATE users SET name = ?, email = ?, updated_at = NOW() WHERE id = ?",
                [$name, $email, $userId]
            );
            
            return $this->getById($userId);
        } catch(Exception $e) {
            throw new Exception('Erreur lors de la mise à jour du profil: ' . $e->getMessage());
        }
    }
    
    // Créer ou mettre à jour le PIN de l'utilisateur
    public function setPin($userId, $pin) {
        try {
            $pinHash = password_hash($pin, PASSWORD_BCRYPT);
            
            // Vérifier si un PIN existe déjà
            $stmt = $this->db->query(
                "SELECT id FROM user_pins WHERE user_id = ?",
                [$userId]
            );
            
            if ($stmt->fetch()) {
                // Mettre à jour le PIN existant
                $this->db->query(
                    "UPDATE user_pins SET pin_hash = ?, updated_at = NOW() WHERE user_id = ?",
                    [$pinHash, $userId]
                );
            } else {
                // Créer un nouveau PIN
                $this->db->query(
                    "INSERT INTO user_pins (user_id, pin_hash) VALUES (?, ?)",
                    [$userId, $pinHash]
                );
            }
            
            return true;
        } catch(Exception $e) {
            throw new Exception('Erreur lors de la définition du PIN: ' . $e->getMessage());
        }
    }
    
    // Vérifier le PIN de l'utilisateur
    public function verifyPin($userId, $pin) {
        try {
            $stmt = $this->db->query(
                "SELECT pin_hash FROM user_pins WHERE user_id = ?",
                [$userId]
            );
            
            $result = $stmt->fetch();
            
            if (!$result) {
                return false;
            }
            
            return password_verify($pin, $result['pin_hash']);
        } catch(Exception $e) {
            throw new Exception('Erreur lors de la vérification du PIN: ' . $e->getMessage());
        }
    }
    // Rechercher des utilisateurs
    public function search($query) {
        try {
            $searchTerm = "%$query%";
            $stmt = $this->db->query(
                "SELECT id, name, email, phone_number, firebase_uid 
                 FROM users 
                 WHERE name LIKE ? OR email LIKE ? OR phone_number LIKE ?
                 LIMIT 10",
                [$searchTerm, $searchTerm, $searchTerm]
            );
            
            return $stmt->fetchAll();
        } catch(Exception $e) {
            throw new Exception('Erreur lors de la recherche des utilisateurs: ' . $e->getMessage());
        }
    }
    
    // Récupérer un utilisateur par email
    public function findByEmail($email) {
        try {
            $stmt = $this->db->query(
                "SELECT id, firebase_uid, phone_number, name, email FROM users WHERE email = ?",
                [$email]
            );
            return $stmt->fetch();
        } catch(Exception $e) {
            throw new Exception('Erreur lors de la recherche par email: ' . $e->getMessage());
        }
    }
    // Récupérer un utilisateur par numéro de téléphone
    public function getByPhone($phoneNumber) {
        try {
            // Normaliser le numéro (enlever espaces, ajouter +221 si absent)
            $normalized = $this->normalizePhone($phoneNumber);
            
            $stmt = $this->db->query(
                "SELECT id, firebase_uid, phone_number, name, email FROM users WHERE phone_number = ?",
                [$normalized]
            );
            return $stmt->fetch();
        } catch(Exception $e) {
            throw new Exception('Erreur lors de la recherche par téléphone: ' . $e->getMessage());
        }
    }
    
    // Normaliser un numéro de téléphone sénégalais
    private function normalizePhone($phone) {
        // Enlever espaces, tirets, parenthèses
        $cleaned = preg_replace('/[\s\-\(\)]/', '', $phone);
        
        // Enlever le + au début
        if (substr($cleaned, 0, 1) === '+') {
            $cleaned = substr($cleaned, 1);
        }
        
        // Si commence par 221, enlever
        if (substr($cleaned, 0, 3) === '221') {
            $cleaned = substr($cleaned, 3);
        }
        
        // Retourner au format standard +221XXXXXXXXX
        return '+221' . $cleaned;
    }
}
?>
