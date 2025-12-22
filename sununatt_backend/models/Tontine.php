<?php
require_once __DIR__ . '/../config/database.php';

class Tontine {
    private $db;
    
    public function __construct() {
        $this->db = new Database();
    }
    
    // Créer une nouvelle tontine
    public function create($name, $description, $amount, $frequency, $startDate, $maxMembers, $createdBy, $uniqueCode, $drawType = 'random') {
        try {
            $this->db->query(
                "INSERT INTO tontines (name, description, amount, frequency, start_date, max_members, created_by, unique_code, draw_type, balance, status) 
                 VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 0.00, 'active')",
                [$name, $description, $amount, $frequency, $startDate, $maxMembers, $createdBy, $uniqueCode, $drawType]
            );
            
            $tontineId = $this->db->lastInsertId();
            
            // Ajouter le créateur comme gestionnaire
            $this->db->query(
                "INSERT INTO tontine_members (tontine_id, user_id, position, status) VALUES (?, ?, 1, 'active')",
                [$tontineId, $createdBy]
            );
            
            return $this->getById($tontineId);
        } catch(Exception $e) {
            throw new Exception('Erreur lors de la création de la tontine: ' . $e->getMessage());
        }
    }
    
    // Récupérer une tontine par ID
    public function getById($tontineId) {
        try {
            $stmt = $this->db->query(
                "SELECT t.*, 
                        (SELECT COUNT(*) FROM tontine_members WHERE tontine_id = t.id AND status = 'active') as current_members,
                        u.name as creator_name
                 FROM tontines t
                 LEFT JOIN users u ON t.created_by = u.id
                 WHERE t.id = ?",
                [$tontineId]
            );
            
            return $stmt->fetch();
        } catch(Exception $e) {
            throw new Exception('Erreur lors de la récupération de la tontine: ' . $e->getMessage());
        }
    }

    // Récupérer une tontine par code unique
    public function getByCode($code) {
        try {
            $stmt = $this->db->query(
                "SELECT t.*, 
                        (SELECT COUNT(*) FROM tontine_members WHERE tontine_id = t.id AND status = 'active') as current_members,
                        u.name as creator_name
                 FROM tontines t
                 LEFT JOIN users u ON t.created_by = u.id
                 WHERE t.unique_code = ?",
                [$code]
            );
            
            return $stmt->fetch();
        } catch(Exception $e) {
            throw new Exception('Erreur lors de la récupération de la tontine par code: ' . $e->getMessage());
        }
    }
    
    // Récupérer les tontines d'un utilisateur
    public function getByUser($userId) {
        try {
            $stmt = $this->db->query(
                "SELECT t.*, 
                        (SELECT COUNT(*) FROM tontine_members WHERE tontine_id = t.id AND status = 'active') as current_members,
                        CASE WHEN t.created_by = ? THEN 'Gestionnaire' ELSE 'Membre' END as user_role
                 FROM tontines t
                 INNER JOIN tontine_members tm ON t.id = tm.tontine_id
                 WHERE tm.user_id = ? AND tm.status = 'active'
                 ORDER BY t.created_at DESC",
                [$userId, $userId]
            );
            
            return $stmt->fetchAll();
        } catch(Exception $e) {
            throw new Exception('Erreur lors de la récupération des tontines: ' . $e->getMessage());
        }
    }
    
    // Mettre à jour une tontine
    public function update($tontineId, $name, $description, $amount, $frequency, $maxMembers) {
        try {
            $this->db->query(
                "UPDATE tontines SET name = ?, description = ?, amount = ?, frequency = ?, max_members = ?, updated_at = NOW() 
                 WHERE id = ?",
                [$name, $description, $amount, $frequency, $maxMembers, $tontineId]
            );
            
            return $this->getById($tontineId);
        } catch(Exception $e) {
            throw new Exception('Erreur lors de la mise à jour de la tontine: ' . $e->getMessage());
        }
    }
    
    // Supprimer une tontine
    public function delete($tontineId) {
        try {
            $this->db->query("DELETE FROM tontines WHERE id = ?", [$tontineId]);
            return true;
        } catch(Exception $e) {
            throw new Exception('Erreur lors de la suppression de la tontine: ' . $e->getMessage());
        }
    }
    
    // Ajouter un membre à une tontine
    public function addMember($tontineId, $userId) {
        try {
            // Vérifier si la tontine est pleine
            $tontine = $this->getById($tontineId);
            if ($tontine['current_members'] >= $tontine['max_members']) {
                throw new Exception('La tontine est pleine');
            }
            
            // Vérifier si l'utilisateur est déjà membre
            $stmt = $this->db->query(
                "SELECT id FROM tontine_members WHERE tontine_id = ? AND user_id = ?",
                [$tontineId, $userId]
            );
            
            if ($stmt->fetch()) {
                throw new Exception('L\'utilisateur est déjà membre de cette tontine');
            }
            
            // Calculer la position
            $stmt = $this->db->query(
                "SELECT MAX(position) as max_pos FROM tontine_members WHERE tontine_id = ?",
                [$tontineId]
            );
            $result = $stmt->fetch();
            $position = ($result['max_pos'] ?? 0) + 1;
            
            // Ajouter le membre
            $this->db->query(
                "INSERT INTO tontine_members (tontine_id, user_id, position, status) VALUES (?, ?, ?, 'active')",
                [$tontineId, $userId, $position]
            );
            
            return true;
        } catch(Exception $e) {
            throw new Exception('Erreur lors de l\'ajout du membre: ' . $e->getMessage());
        }
    }
    
    // Retirer un membre
    public function removeMember($tontineId, $userId) {
        try {
            $this->db->query(
                "UPDATE tontine_members SET status = 'removed' WHERE tontine_id = ? AND user_id = ?",
                [$tontineId, $userId]
            );
            return true;
        } catch(Exception $e) {
            throw new Exception('Erreur lors du retrait du membre: ' . $e->getMessage());
        }
    }
    
    // Récupérer les membres d'une tontine
    public function getMembers($tontineId) {
        try {
            $stmt = $this->db->query(
                "SELECT tm.*, u.name, u.phone_number, u.email
                 FROM tontine_members tm
                 INNER JOIN users u ON tm.user_id = u.id
                 WHERE tm.tontine_id = ? AND tm.status = 'active'
                 ORDER BY tm.position",
                [$tontineId]
            );
            
            return $stmt->fetchAll();
        } catch(Exception $e) {
            throw new Exception('Erreur lors de la récupération des membres: ' . $e->getMessage());
        }
    }

    // Mettre à jour la caisse
    public function updateBalance($tontineId, $amountChange) {
        try {
            $this->db->query(
                "UPDATE tontines SET balance = balance + ? WHERE id = ?",
                [$amountChange, $tontineId]
            );
            return true;
        } catch(Exception $e) {
            throw new Exception('Erreur lors de la mise à jour de la caisse: ' . $e->getMessage());
        }
    }

    // Vider la caisse (lors d'un tirage)
    public function resetBalance($tontineId) {
        try {
            $this->db->query(
                "UPDATE tontines SET balance = 0 WHERE id = ?",
                [$tontineId]
            );
            return true;
        } catch(Exception $e) {
            throw new Exception('Erreur lors du reset de la caisse: ' . $e->getMessage());
        }
    }
}
?>
