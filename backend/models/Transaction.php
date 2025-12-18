<?php
require_once __DIR__ . '/../config/database.php';

class Transaction {
    private $db;
    
    public function __construct() {
        $this->db = new Database();
    }
    
    // Créer une transaction
    public function create($tontineId, $userId, $amount, $type, $description = null) {
        try {
            $this->db->query(
                "INSERT INTO transactions (tontine_id, user_id, amount, transaction_type, description, status) 
                 VALUES (?, ?, ?, ?, ?, 'completed')",
                [$tontineId, $userId, $amount, $type, $description]
            );
            
            return $this->db->lastInsertId();
        } catch(Exception $e) {
            throw new Exception('Erreur lors de la création de la transaction: ' . $e->getMessage());
        }
    }
    
    // Récupérer les transactions d'une tontine
    public function getByTontine($tontineId) {
        try {
            $stmt = $this->db->query(
                "SELECT t.*, u.name as user_name
                 FROM transactions t
                 INNER JOIN users u ON t.user_id = u.id
                 WHERE t.tontine_id = ?
                 ORDER BY t.transaction_date DESC",
                [$tontineId]
            );
            
            return $stmt->fetchAll();
        } catch(Exception $e) {
            throw new Exception('Erreur lors de la récupération des transactions: ' . $e->getMessage());
        }
    }
    
    // Récupérer les transactions d'un utilisateur
    public function getByUser($userId) {
        try {
            $stmt = $this->db->query(
                "SELECT t.*, ton.name as tontine_name
                 FROM transactions t
                 INNER JOIN tontines ton ON t.tontine_id = ton.id
                 WHERE t.user_id = ?
                 ORDER BY t.transaction_date DESC",
                [$userId]
            );
            
            return $stmt->fetchAll();
        } catch(Exception $e) {
            throw new Exception('Erreur lors de la récupération des transactions: ' . $e->getMessage());
        }
    }
    
    // Calculer le total des contributions pour une tontine
    public function getTotalContributions($tontineId) {
        try {
            $stmt = $this->db->query(
                "SELECT SUM(amount) as total FROM transactions 
                 WHERE tontine_id = ? AND transaction_type = 'contribution' AND status = 'completed'",
                [$tontineId]
            );
            
            $result = $stmt->fetch();
            return $result['total'] ?? 0;
        } catch(Exception $e) {
            throw new Exception('Erreur lors du calcul du total: ' . $e->getMessage());
        }
    }
    
    // Mettre à jour le statut d'une transaction
    public function updateStatus($transactionId, $status) {
        try {
            $this->db->query(
                "UPDATE transactions SET status = ? WHERE id = ?",
                [$status, $transactionId]
            );
            return true;
        } catch(Exception $e) {
            throw new Exception('Erreur lors de la mise à jour du statut: ' . $e->getMessage());
        }
    }
}
?>
