<?php
require_once __DIR__ . '/../models/Tontine.php';

class TontineController {
    private $tontineModel;
    
    public function __construct() {
        $this->tontineModel = new Tontine();
    }
    
    // Créer une tontine
    public function create() {
        try {
            $data = json_decode(file_get_contents('php://input'), true);
            
            if (!isset($data['name']) || !isset($data['amount']) || !isset($data['frequency']) || 
                !isset($data['start_date']) || !isset($data['created_by'])) {
                http_response_code(400);
                echo json_encode([
                    'success' => false,
                    'message' => 'Données manquantes'
                ]);
                return;
            }
            
            // Utiliser le code fourni ou en générer un nouveau
            $uniqueCode = isset($data['unique_code']) && !empty($data['unique_code']) 
                ? $data['unique_code'] 
                : strtoupper(substr(md5(uniqid(mt_rand(), true)), 0, 8));

            $tontine = $this->tontineModel->create(
                $data['name'],
                $data['description'] ?? '',
                $data['amount'],
                $data['frequency'],
                $data['start_date'],
                $data['max_members'] ?? 10,
                $data['created_by'],
                $uniqueCode,
                $data['draw_type'] ?? 'random'
            );
            
            // Gérer les invitations par email
            if (isset($data['invited_emails']) && is_array($data['invited_emails'])) {
                require_once __DIR__ . '/../models/User.php';
                $userModel = new User();
                
                foreach ($data['invited_emails'] as $email) {
                    $user = $userModel->findByEmail(trim($email));
                    if ($user) {
                        try {
                            $this->tontineModel->addMember($tontine['id'], $user['id']);
                        } catch (Exception $e) {
                            // Ignorer si déjà membre ou plein, continuer pour les autres
                        }
                    } else {
                        // TODO: Envoyer un email d'invitation si l'utilisateur n'existe pas encore
                        // Pour l'instant on ignore
                    }
                }
                
                // Rafraîchir les données de la tontine (membres)
                $tontine = $this->tontineModel->getById($tontine['id']);
            }
            
            http_response_code(201);
            echo json_encode([
                'success' => true,
                'message' => 'Tontine créée avec succès',
                'data' => $tontine
            ]);
            
        } catch(Exception $e) {
            http_response_code(500);
            echo json_encode([
                'success' => false,
                'message' => 'Erreur lors de la création',
                'error' => $e->getMessage()
            ]);
        }
    }
    
    // Rejoindre une tontine via code
    public function joinByCode() {
        try {
            $data = json_decode(file_get_contents('php://input'), true);
            
            if (!isset($data['user_id']) || !isset($data['code'])) {
                http_response_code(400);
                echo json_encode([
                    'success' => false,
                    'message' => 'Données manquantes (user_id, code)'
                ]);
                return;
            }

            $code = trim($data['code']);
            $tontine = $this->tontineModel->getByCode($code);
            
            if (!$tontine) {
                http_response_code(404);
                echo json_encode([
                    'success' => false,
                    'message' => 'Tontine introuvable avec ce code'
                ]);
                return;
            }

            // Vérifier si déjà membre via addMember (qui gère l'exception)
            try {
                $this->tontineModel->addMember($tontine['id'], $data['user_id']);
                
                http_response_code(200);
                echo json_encode([
                    'success' => true,
                    'message' => 'Vous avez rejoint la tontine avec succès',
                    'data' => $tontine
                ]);
            } catch (Exception $e) {
                http_response_code(400);
                 echo json_encode([
                    'success' => false,
                    'message' => $e->getMessage()
                ]);
            }
            
        } catch(Exception $e) {
            http_response_code(500);
            echo json_encode([
                'success' => false,
                'message' => 'Erreur lors de la tentative de rejoindre',
                'error' => $e->getMessage()
            ]);
        }
    }

    // Envoyer une invitation par email ou ajouter direct si user existe
    public function sendInviteEmail() {
        try {
            $data = json_decode(file_get_contents('php://input'), true);
            
            if (!isset($data['email']) || !isset($data['tontine_id']) || !isset($data['tontine_name'])) {
                http_response_code(400);
                echo json_encode(['success' => false, 'message' => 'Données manquantes']);
                return;
            }

            $email = trim($data['email']);
            $tontineId = $data['tontine_id'];

            // Vérifier si l'utilisateur existe dans la base
            require_once __DIR__ . '/../models/User.php';
            $userModel = new User();
            $existingUser = $userModel->findByEmail($email);

            $messageResponse = "";

            if ($existingUser) {
                // L'utilisateur existe, on l'ajoute directement
                try {
                    $this->tontineModel->addMember($tontineId, $existingUser['id']);
                    $messageResponse = "Utilisateur ajouté à la tontine avec succès.";
                } catch (Exception $e) {
                    $messageResponse = "L'utilisateur existe mais : " . $e->getMessage();
                }
            } else {
                $messageResponse = "Invitation envoyée par email.";
            }

            // Envoyer l'email (notification ou invitation)
            $to = $email;
            $subject = "Invitation à rejoindre la tontine " . $data['tontine_name'];
            $code = $data['unique_code'] ?? 'NON DISPONIBLE';
            $link = "https://sununatt.com/join/" . urlencode($code);
            
            $message = "Bonjour,\n\nVous avez été invité à rejoindre la tontine '" . $data['tontine_name'] . "'.\n" .
                       "Votre code unique d'invitation est : $code\n\n" .
                       ($existingUser ? "Vous avez été ajouté directement en tant que membre.\n" : "Créez un compte et utilisez ce code pour rejoindre.\n") .
                       "Lien direct : $link\n\n" .
                       "L'équipe SunuNatt.";
                       
            $headers = 'From: no-reply@sununatt.com' . "\r\n" .
                       'Reply-To: no-reply@sununatt.com' . "\r\n" .
                       'X-Mailer: PHP/' . phpversion();

            // Tenter l'envoi de mail sans bloquer (suppression des erreurs avec @)
            // En local, mail() peut échouer ou prendre du temps
            @mail($to, $subject, $message, $headers);

            http_response_code(200);
            echo json_encode(['success' => true, 'message' => $messageResponse]);

        } catch(Exception $e) {
            http_response_code(500);
            echo json_encode([
                'success' => false,
                'message' => 'Erreur lors de l\'invitation',
                'error' => $e->getMessage()
            ]);
        }
    }

    // Récupérer les tontines d'un utilisateur
    public function getUserTontines($userId) {
        try {
            $tontines = $this->tontineModel->getByUser($userId);
            
            http_response_code(200);
            echo json_encode([
                'success' => true,
                'data' => $tontines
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
    
    // Récupérer les détails d'une tontine
    public function getDetails($tontineId) {
        try {
            $tontine = $this->tontineModel->getById($tontineId);
            
            if (!$tontine) {
                http_response_code(404);
                echo json_encode([
                    'success' => false,
                    'message' => 'Tontine non trouvée'
                ]);
                return;
            }
            
            http_response_code(200);
            echo json_encode([
                'success' => true,
                'data' => $tontine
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
    
    // Mettre à jour une tontine
    public function update($tontineId) {
        try {
            $data = json_decode(file_get_contents('php://input'), true);
            
            $tontine = $this->tontineModel->update(
                $tontineId,
                $data['name'],
                $data['description'] ?? '',
                $data['amount'],
                $data['frequency'],
                $data['max_members'] ?? 10
            );
            
            http_response_code(200);
            echo json_encode([
                'success' => true,
                'message' => 'Tontine mise à jour',
                'data' => $tontine
            ]);
            
        } catch(Exception $e) {
            http_response_code(500);
            echo json_encode([
                'success' => false,
                'message' => 'Erreur lors de la mise à jour',
                'error' => $e->getMessage()
            ]);
        }
    }
    
    // Supprimer une tontine
    public function delete($tontineId) {
        try {
            $this->tontineModel->delete($tontineId);
            
            http_response_code(200);
            echo json_encode([
                'success' => true,
                'message' => 'Tontine supprimée'
            ]);
            
        } catch(Exception $e) {
            http_response_code(500);
            echo json_encode([
                'success' => false,
                'message' => 'Erreur lors de la suppression',
                'error' => $e->getMessage()
            ]);
        }
    }
    
    // Ajouter un membre
    public function addMember($tontineId) {
        try {
            $data = json_decode(file_get_contents('php://input'), true);
            
            if (!isset($data['user_id'])) {
                http_response_code(400);
                echo json_encode([
                    'success' => false,
                    'message' => 'user_id requis'
                ]);
                return;
            }
            
            $this->tontineModel->addMember($tontineId, $data['user_id']);
            
            http_response_code(200);
            echo json_encode([
                'success' => true,
                'message' => 'Membre ajouté'
            ]);
            
        } catch(Exception $e) {
            http_response_code(500);
            echo json_encode([
                'success' => false,
                'message' => 'Erreur lors de l\'ajout',
                'error' => $e->getMessage()
            ]);
        }
    }
    
    // Retirer un membre
    public function removeMember($tontineId, $userId) {
        try {
            $this->tontineModel->removeMember($tontineId, $userId);
            
            http_response_code(200);
            echo json_encode([
                'success' => true,
                'message' => 'Membre retiré'
            ]);
            
        } catch(Exception $e) {
            http_response_code(500);
            echo json_encode([
                'success' => false,
                'message' => 'Erreur lors du retrait',
                'error' => $e->getMessage()
            ]);
        }
    }
    
    // Récupérer les membres
    // Récupérer les membres
    public function getMembers($tontineId) {
        try {
            $members = $this->tontineModel->getMembers($tontineId);
            
            http_response_code(200);
            echo json_encode([
                'success' => true,
                'data' => $members
            ]);
            
        } catch(Exception $e) {
            http_response_code(500);
            echo json_encode([
                'success' => false,
                'message' => 'Erreur lors de la récupération des membres',
                'error' => $e->getMessage()
            ]);
        }
    }

    // Exécuter un tirage
    public function runDraw($tontineId) {
        try {
            $data = json_decode(file_get_contents('php://input'), true);
            $tontine = $this->tontineModel->getById($tontineId);
            
            if (!$tontine) {
                http_response_code(404);
                echo json_encode(['success' => false, 'message' => 'Tontine non trouvée']);
                return;
            }

            if ($tontine['balance'] <= 0) {
                http_response_code(400);
                echo json_encode(['success' => false, 'message' => 'La caisse est vide']);
                return;
            }

            $winnerId = null;
            $members = $this->tontineModel->getMembers($tontineId);

            if ($tontine['draw_type'] === 'random') {
                // Tirage au sort parmi les membres qui n'ont pas encore gagné
                // TODO: Gérer l'historique des gains pour ne pas tirer deux fois la même personne
                // Pour l'instant on tire au sort parmi tous les membres
                if (empty($members)) {
                    throw new Exception('Aucun membre dans cette tontine');
                }
                $winner = $members[array_rand($members)];
                $winnerId = $winner['user_id'];
            } else {
                // Tirage fixe (choisi par le gestionnaire)
                if (!isset($data['winner_id'])) {
                    http_response_code(400);
                    echo json_encode(['success' => false, 'message' => 'winner_id requis pour un tirage fixe']);
                    return;
                }
                $winnerId = $data['winner_id'];
            }

            // Créer la transaction de payout
            require_once __DIR__ . '/../models/Transaction.php';
            $transactionModel = new Transaction();
            $transactionModel->create(
                $tontineId,
                $winnerId,
                $tontine['balance'],
                'payout',
                'Gain du tirage'
            );

            // Vider la caisse
            $this->tontineModel->resetBalance($tontineId);

            http_response_code(200);
            echo json_encode([
                'success' => true,
                'message' => 'Tirage effectué avec succès',
                'data' => [
                    'winner_id' => $winnerId,
                    'amount' => $tontine['balance']
                ]
            ]);

        } catch(Exception $e) {
            http_response_code(500);
            echo json_encode([
                'success' => false,
                'message' => 'Erreur lors du tirage',
                'error' => $e->getMessage()
            ]);
        }
    }
}
?>
