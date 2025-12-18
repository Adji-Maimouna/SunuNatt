<?php
require_once __DIR__ . '/../models/Transaction.php';

class TransactionController {
    private $transactionModel;
    
    public function __construct() {
        $this->transactionModel = new Transaction();
    }
    
    // Créer une transaction
    public function create() {
        try {
            $data = json_decode(file_get_contents('php://input'), true);
            
            if (!isset($data['tontine_id']) || !isset($data['user_id']) || 
                !isset($data['amount']) || !isset($data['type'])) {
                http_response_code(400);
                echo json_encode([
                    'success' => false,
                    'message' => 'Données manquantes'
                ]);
                return;
            }
            
            $transactionId = $this->transactionModel->create(
                $data['tontine_id'],
                $data['user_id'],
                $data['amount'],
                $data['type'],
                $data['description'] ?? null
            );

            // Mettre à jour la caisse de la tontine si c'est une contribution
            if ($data['type'] === 'contribution') {
                require_once __DIR__ . '/../models/Tontine.php';
                $tontineModel = new Tontine();
                $tontineModel->updateBalance($data['tontine_id'], $data['amount']);
            }
            
            http_response_code(201);
            echo json_encode([
                'success' => true,
                'message' => 'Transaction créée et caisse mise à jour',
                'data' => ['id' => $transactionId]
            ]);
            
        } catch(Exception $e) {
            http_response_code(500);
            echo json_encode([
                'success' => false,
                'message' => 'Erreur lors de la création ou mise à jour de la caisse',
                'error' => $e->getMessage()
            ]);
        }
    }
    
    // Récupérer les transactions d'une tontine
    public function getByTontine($tontineId) {
        try {
            $transactions = $this->transactionModel->getByTontine($tontineId);
            
            http_response_code(200);
            echo json_encode([
                'success' => true,
                'data' => $transactions
            ]);
            
        } catch(Exception $e) {
            http_response_code(500);
            echo json_encode([
                'success' => false,
                'message' => 'Erreur lors de la récupération',
                'error' => $e->getMessage()
            ]);
        }
    }
    
    // Récupérer les transactions d'un utilisateur
    public function getByUser($userId) {
        try {
            $transactions = $this->transactionModel->getByUser($userId);
            
            http_response_code(200);
            echo json_encode([
                'success' => true,
                'data' => $transactions
            ]);
            
        } catch(Exception $e) {
            http_response_code(500);
            echo json_encode([
                'success' => false,
                'message' => 'Erreur lors de la récupération',
                'error' => $e->getMessage()
            ]);
        }
    }
    
    // Récupérer le total des contributions
    public function getTotalContributions($tontineId) {
        try {
            $total = $this->transactionModel->getTotalContributions($tontineId);
            
            http_response_code(200);
            echo json_encode([
                'success' => true,
                'data' => ['total' => $total]
            ]);
            
        } catch(Exception $e) {
            http_response_code(500);
            echo json_encode([
                'success' => false,
                'message' => 'Erreur lors du calcul',
                'error' => $e->getMessage()
            ]);
        }
    }
}
?>
