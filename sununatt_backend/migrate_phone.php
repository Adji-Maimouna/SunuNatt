<?php
require_once __DIR__ . '/config/database.php';

try {
    $db = new Database();
    $conn = $db->getConnection();
    
    // Modifier la colonne phone_number pour autoriser NULL
    $sql = "ALTER TABLE users MODIFY phone_number VARCHAR(20) NULL";
    $conn->exec($sql);
    
    echo "Migration réussie : phone_number accepte maintenant les valeurs NULL.";
} catch(PDOException $e) {
    echo "Erreur lors de la migration : " . $e->getMessage();
}
?>
