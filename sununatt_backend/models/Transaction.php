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

    // Récupérer le dernier payout (pour vérification de fréquence)
    public function getLastPayout($tontineId) {
        try {
            $stmt = $this->db->query(
                "SELECT * FROM transactions 
                 WHERE tontine_id = ? AND transaction_type = 'payout' 
                 ORDER BY transaction_date DESC LIMIT 1",
                [$tontineId]
            );
            return $stmt->fetch();
        } catch(Exception $e) {
            return null;
        }
    }

    // Compter les contributions d'un utilisateur dans une tontine
    public function countUserContributions($tontineId, $userId) {
        try {
            $stmt = $this->db->query(
                "SELECT COUNT(*) as count FROM transactions 
                 WHERE tontine_id = ? AND user_id = ? AND transaction_type = 'contribution'",
                [$tontineId, $userId]
            );
            $result = $stmt->fetch();
            return $result['count'] ?? 0;
        } catch(Exception $e) {
            return 0;
        }
    }

    // Vérifier si tous les membres actifs ont payé au moins N fois
    public function checkAllMembersPaid($tontineId, $minCount) {
        try {
            // 1. Compter les membres actifs
            $stmt = $this->db->query(
                "SELECT COUNT(*) as count FROM tontine_members WHERE tontine_id = ? AND status = 'active'",
                [$tontineId]
            );
            $totalMembers = $stmt->fetch()['count'];
            
            if ($totalMembers == 0) return false;

            // 2. Compter combien de membres ont payé au moins $minCount fois
            // Requête un peu complexe : on groupe par user_id et on compte ceux qui ont >= minCount
            $stmt = $this->db->query(
                "SELECT COUNT(*) as paid_members_count FROM (
                    SELECT user_id, COUNT(*) as contributions
                    FROM transactions
                    WHERE tontine_id = ? AND transaction_type = 'contribution'
                    GROUP BY user_id
                    HAVING contributions >= ?
                ) as valid_payers",
                [$tontineId, $minCount]
            );
            
            $paidMembers = $stmt->fetch()['paid_members_count'];
            
            return $paidMembers >= $totalMembers;
        } catch(Exception $e) {
            return false;
        }
    }
}
?>
