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
            
            // Gérer les invitations par téléphone
            if (isset($data['invited_phones']) && is_array($data['invited_phones'])) {
                require_once __DIR__ . '/../models/User.php';
                $userModel = new User();
                
                foreach ($data['invited_phones'] as $phone) {
                    $user = $userModel->getByPhone(trim($phone));
                    if ($user) {
                        try {
                            $this->tontineModel->addMember($tontine['id'], $user['id']);
                        } catch (Exception $e) {
                            // Ignorer si déjà membre ou plein, continuer pour les autres
                        }
                    } else {
                        // TODO: Envoyer une invitation SMS si l'utilisateur n'existe pas encore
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

    // Envoyer une invitation par téléphone ou ajouter direct si user existe
    public function sendInvitePhone() {
        try {
            $data = json_decode(file_get_contents('php://input'), true);
            
            if (!isset($data['phone']) || !isset($data['tontine_id']) || !isset($data['tontine_name'])) {
                http_response_code(400);
                echo json_encode(['success' => false, 'message' => 'Données manquantes']);
                return;
            }

            $phone = trim($data['phone']);
            $tontineId = $data['tontine_id'];

            // Vérifier si l'utilisateur existe dans la base
            require_once __DIR__ . '/../models/User.php';
            $userModel = new User();
            $existingUser = $userModel->getByPhone($phone);

            $messageResponse = "";
            $isSuccess = true;

            if ($existingUser) {
                // L'utilisateur existe, on l'ajoute directement
                try {
                    $this->tontineModel->addMember($tontineId, $existingUser['id']);
                    $messageResponse = "Utilisateur ajouté à la tontine avec succès.";
                } catch (Exception $e) {
                    // Si l'ajout échoue (déjà membre, tontine pleine, etc.)
                    $isSuccess = false;
                    $messageResponse = $e->getMessage();
                }
            } else {
                $messageResponse = "Utilisateur introuvable avec ce numéro.";
                $isSuccess = false;
            }

            // Envoyer le SMS (notification ou invitation)
            // TODO: Intégrer un service SMS (Twilio, Nexmo, etc.)
            // Pour l'instant on simule l'envoi
            $code = $data['unique_code'] ?? 'NON DISPONIBLE';
            $link = "https://sununatt.com/join/" . urlencode($code);
            
            $message = "Bonjour,\n\nVous avez été invité à rejoindre la tontine '" . $data['tontine_name'] . "'.\n" .
                       "Votre code unique d'invitation est : $code\n\n" .
                       ($existingUser ? "Vous avez été ajouté directement en tant que membre.\n" : "Créez un compte et utilisez ce code pour rejoindre.\n") .
                       "Lien direct : $link\n\n" .
                       "L'équipe SunuNatt.";

            // TODO: Envoyer le SMS réel ici
            // Pour l'instant on log juste le message
            error_log("SMS à envoyer à $phone: $message");

            http_response_code($isSuccess ? 200 : 400);
            echo json_encode(['success' => $isSuccess, 'message' => $messageResponse]);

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
            
            if ($tontine) {
                // Calculer la date de prochain paiement dynamique
                $startDate = new DateTime($tontine['start_date']);
                $now = new DateTime();
                $daysSinceStart = $startDate->diff($now)->days;
                
                $freqDays = 30;
                $freq = strtolower($tontine['frequency']);
                
                if ($freq === 'quotidien' || $freq === 'daily') $freqDays = 1;
                if ($freq === 'hebdomadaire' || $freq === 'hebdo' || $freq === 'weekly') $freqDays = 7;
                
                $currentPeriodIndex = floor($daysSinceStart / $freqDays);
                
                // Vérifier si TOUS les membres ont payé pour la période actuelle
                require_once __DIR__ . '/../models/Transaction.php';
                $transactionModel = new Transaction();
                // On vérifie si tout le monde a payé le tour actuel (donc currentPeriodIndex + 1 contribution)
                $allPaid = $transactionModel->checkAllMembersPaid($tontineId, $currentPeriodIndex + 1);
                
                // Si tout le monde a payé, on passe à la période suivante
                $targetPeriod = $allPaid ? ($currentPeriodIndex + 1) : $currentPeriodIndex;
                
                // Calculer la date : StartDate + (targetPeriod + 1) * freqDays
                $nextDate = clone $startDate;
                $nextDate->modify("+" . (($targetPeriod + 1) * $freqDays) . " days");
                
                $tontine['next_payment_date'] = $nextDate->format('Y-m-d');
                $tontine['current_period'] = $currentPeriodIndex + 1;
                
                http_response_code(200);
                echo json_encode(['success' => true, 'data' => $tontine]);
            } else {
                http_response_code(404);
                echo json_encode(['success' => false, 'message' => 'Tontine non trouvée']);
            }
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
    // Récupérer les membres d'une tontine avec statut de paiement
    public function getMembers($tontineId) {
        try {
            $members = $this->tontineModel->getMembers($tontineId);
            $tontine = $this->tontineModel->getById($tontineId);
            
            // Calculer le nombre de paiements attendus
            $startDate = new DateTime($tontine['start_date']);
            $now = new DateTime();
            $daysSinceStart = $startDate->diff($now)->days;
            
            $freqDays = 30; // Default Mensuel
            $freq = strtolower($tontine['frequency']);
            
            if ($freq === 'quotidien' || $freq === 'daily') $freqDays = 1;
            if ($freq === 'hebdomadaire' || $freq === 'hebdo' || $freq === 'weekly') $freqDays = 7;
            
            // Nombre de périodes COMPLÈTES écoulées
            // On est en retard que si on a pas payé les périodes FINIES
            $expectedPayments = floor($daysSinceStart / $freqDays);
            
            // Récupérer les transactions de contribution pour compter par membre
            require_once __DIR__ . '/../models/Transaction.php';
            $transactionModel = new Transaction();
            
            foreach ($members as &$member) {
                // Compter les contributions réussies de ce membre
                // Note: Idéalement faire ça en SQL pour perf, mais ici en boucle pour simplicité
                // On suppose une méthode qui compte ou on récupère tout
                // Simplification: on va compter dans getMembers SQL ou ici une requête légère
                // Pour l'instant on fait une requête par membre (pas très opti mais fonctionnel pour petit volume)
                
                // TODO: Optimiser avec une requête SQL groupée dans le modèle
                $contributions = $transactionModel->countUserContributions($tontineId, $member['user_id']);
                
                $member['expected_contributions'] = $expectedPayments;
                $member['actual_contributions'] = $contributions;
                $member['payment_status'] = ($contributions < $expectedPayments) ? 'late' : 'up_to_date';
                $member['late_amount'] = max(0, ($expectedPayments - $contributions) * $tontine['amount']);
            }
            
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

            // 1. Vérifier la fréquence des tirages
            require_once __DIR__ . '/../models/Transaction.php';
            $transactionModel = new Transaction();
            $lastPayout = $transactionModel->getLastPayout($tontineId);

            if ($lastPayout) {
                $lastPayoutDate = new DateTime($lastPayout['transaction_date']);
                $now = new DateTime();
                $interval = $lastPayoutDate->diff($now)->days;

                $minDays = 0;
                $freq = strtolower($tontine['frequency']);
                
                if ($freq == 'quotidien' || $freq == 'daily') $minDays = 1;
                else if ($freq == 'hebdomadaire' || $freq == 'hebdo' || $freq == 'weekly') $minDays = 7;
                else if ($freq == 'mensuel' || $freq == 'monthly') $minDays = 30;

                if ($minDays > 0 && $interval < $minDays) {
                    $nextDrawDate = $lastPayoutDate->modify("+$minDays days")->format('d/m/Y');
                    http_response_code(400);
                    echo json_encode([
                        'success' => false, 
                        'message' => "Le prochain tirage ne peut être fait que le $nextDrawDate (Attente de $minDays jours)"
                    ]);
                    return;
                }
            }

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
